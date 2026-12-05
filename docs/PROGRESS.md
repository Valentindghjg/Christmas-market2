# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-04 to 2026-12-05 (CM2-EVENTROBUX committed to CM2-32/33b merged with G9d-b, 18 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md) (CM2-SAVETOLERANT Amendment 2).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).
Entries of 2026-12-05 and 2026-12-04 from the CM2-RECEIPTCAP/DECORECON-b era and older (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD to the CM2-GAMEPAD merge (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD (12-05 review) and older (16 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md)

## 2026-12-05 Merge of wip/CM2-32-33b (7a852a4) into wip/CM2-REBIRTH (reviewer, tier L; wip, Studio pending)
- Merge of G9d-b, 32/33b, main cddb98c and RC10-FULLFIX into REBIRTH: 15 conflicts resolved. Schema 33 chain 29 to 31 to 32 to 33 (rebirth step keys on 32; both HqFrame and Rebirth fields in new and legacy-v1 saves, validated in that order); schema-only test conflicts go to 33.
- Reset coverage: rebirth sets hqMoved, resets hqPlacement to HqFrame.default(), drops Cashier2/3 with HQ 1 and staff reset, keeps the DECORECON-b crate (placed decor back to the crate, full crate to DecorFull). Runtime-only unlocks, event pack decor and purchases untouched; GAMEPAD has no state.
- `lune run tools/check.luau --fix`: PASS stylua, selene, rojo, tests 1717/1717.
- Own decisions (hqMoved on rebirth, hqPlacement reset after layout, reset-set test extended, GAME_DESIGN bullet) are minor details.
- Open: the Playtest step is 107 in code, but the plan (step 12), CLAUDE_BACKLOG and DECISION_LOG still say 106 and 107 collides with SEASON2-c, so the planner must renumber SEASON2-c, SEASON_FLIP and the SHOPAPPEAL steps. If REBIRTH misses the freeze, this merge needs a plan amendment to the optional-field variant.
- Studio: not run (wip branch, deferred; step 107, smoke and full run stay in the merge chain).

## 2026-12-05 CM2-REBIRTH reviewed and committed on wip/CM2-REBIRTH (reviewer, tier L; wip, Studio pending)
- Review: plan plus Amendment 1 (A1-A6) done. Schema 29 to 33 migration versioned and tested (old saves load, missing record becomes {0,0}, broken record refused); every check in `_rebirth` runs before the first change, a repeated Confirm hits StaleRebirth or the request record; own 2/60 s limiter plus the global one; `TEST_FIELDS.rebirths` only reachable through the Studio hook; `summaryOf` clamps cash to 1e12; paid cash kept as min(cash, paidCash); en and de keys; no product, no Creator Hub.
- Checks: `lune run tools/check.luau` CHECK PASS stylua ok, selene ok, tests=1606/1606, rojo ok.
- Own decisions accepted as minor details. Existing tests changed only by the schema 29 to 33 expectation.
- Studio: pending (wip branch, no merge before SEASON2-D and RC10; REBASE: the 29 to 33 step becomes 31 to 32 to 33 after the post-ad rebase). PROGRESS archiving (20 KB rule) happens on main at merge.

## 2026-12-05 CM2-SHOPAPPEAL-a committed on wip/CM2-SHOPAPPEAL-a (reviewer, tier L, Studio deferred; not merged to main)
- Branch `wip/CM2-SHOPAPPEAL-a` (built on `main` e1c215b8, then `main` 3b349d2c merged in; queueLength now sums all station queues); plan `docs/plans/CM2-SHOPAPPEAL-a.md` incl. Amendment 1. Merges after SAVETOLERANT (merge `main` in first; conflict list in the plan).
- `lune run tools/check.luau --fix`: PASS stylua, selene, rojo, tests 1722/1722 after the main merge (was 1672/1672 before: 1651 + 21 new test functions; the plan's 22 counted the extended OfferRotation config test).
- Reviewed: Shop.OfferAsk/OfferAnswer validated (exact keys, trigger and answer sets), own limiter 6/10 s, the client never names a product, server picks among MonetizationService:offerable (same checks as Shop.Prompt), one offer per 240 s across all sources, 60 s after a purchase; no grant, receipt or save change; texts only as Localization keys; analytics in pcall.
- Plan clarification: hq level < 1 counts as 1. Residual: "shopSetBoost at cap -> Busy pick nil" not in step 110 (headless covers the pick).
- Studio: deferred (batch): step 110 + smoke + real-click M1-M5 (desktop and phone) on the build merged after SAVETOLERANT, queued in "Studio-Test ausstehend". Not run.

## 2026-12-05 Batch branch for Studio: wip/CM2-RC10-BATCH (reviewer, merges only; not on `main`)
- Batch branch for Studio: `origin/main` 46ba537c plus `wip/CM2-ROBUXID` (1386d026, parts A+B) and `wip/CM2-SAVETOLERANT` (c44d170); no feature edits, doc conflicts only (BACKLOG_INDEX, CLAUDE_BACKLOG, DECISION_LOG, PROGRESS) resolved keeping both sides; schema stays 32.
- `lune run tools/check.luau --fix`: CHECK PASS stylua, selene, rojo, tests 1701/1701 (1689 main + 12 SAVETOLERANT, ROBUXID adds 0); `art.luau verify`: 159 integrated, 0 pending, 0 failed.
- Studio: not run. Queued before `main`: smoke, 53 (28/0), 51s, 51e, 64, GetProductInfo of the 6 IDs, step 106 SAVE_TOLERANT (see "Studio-Test ausstehend").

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

## 2026-12-05 CM2-ROBUXID, CM2-EVENTROBUX-m and CM2-SAVETOLERANT merged to main (reviewer; merge 9e2df036 of `wip/CM2-RC10-BATCH` c4bfbe3a onto main 46ba537c, merge chain: ROBUXID, then SAVETOLERANT (6a))
- Check on the merge: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1701/1701; no conflicts. Owner confirmed all 6 products directly in the dispatcher chat (DECISION_LOG on the branch).
- Studio (e9cca469, synced, schema 32, at c4bfbe3a): runner smoke 18/18 PASS; 106 SAVE_TOLERANT (held kept over inject, sale cash 9078 -> 9148 and rejoin), 53 (28 live, 0 ComingSoon, prompts refused, absent buyer NotProcessedYet), 51s (granted once +149, sold 1740 x2), 51e (Starlight Buy, unlocked once +199, pack +3 x5 once, kept after rejoin), 64 (18 species, 9 event templates read-only: 6-7 MeshParts, heights 6.26/8.35/10.43) PASS.
- GetProductInfo: 3740076988 149, 3740077120 149, 3740077239 199, 3740077353 199, 3740077450 199, 3740077550 29, all IsForSale; 7 shop tabs fit at 1564x730; console clean.
- Residuals (RC10 live check (8)): step 64 does not place the 3 event species in the world (display, pickup, roof, carried, NPC art unchecked); the owner's live test purchase of one tree product; the 3 event trees share one shop picture (CM2-UISTYLEAUDIT / Batch 17 input).
- Backlog: CM2-ROBUXID, CM2-EVENTROBUX-m, CM2-SAVETOLERANT ticked; PC-54 erledigt; queue entries replaced by the residuals; index rows 5, 6, 57 removed and renumbered, 54 rows = 54 open entries; SHOPAPPEAL-a now `ready`.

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

## 2026-12-05 CM2-SHOPAPPEAL-a merged into wip/CM2-SHOPAPPEAL-b (reviewer, merge commit on `wip/CM2-SHOPAPPEAL-b`; not on main)
- Merged `wip/CM2-SHOPAPPEAL-a` c54a692d (contains `main` 3b349d2c) into -b (31b32033 / e97ba052); no code conflicts (UiKit sliceBusy guard plus requestShop, UiTheme Cashier2/3 icons plus -b HUD layout, ShopView -b value row with ROBUXID tabs, RunPlaytest steps 104, 105, 106, 110, 111 in order); docs merged from both sides, index 54 rows.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1738/1738 (combined a+b build).
- Studio: deferred (batch), steps 110 and 111 plus smoke and the real-click lists run on this merged head. Not run.

## 2026-12-05 CM2-SHOPAPPEAL-b merged into wip/CM2-SHOPAPPEAL-c (reviewer, merge commit on `wip/CM2-SHOPAPPEAL-c`; not on main)
- Merged `wip/CM2-SHOPAPPEAL-b` 6f49c3b7 (a + b + `main` 3b349d2c) into -c (3f290130); no code conflicts (147 files); docs merged from both sides (-c plan kept with its clarification, index 54 rows, -c at row 7).
- Reviewed in the merged `MonetizationService`: `_announce` only at `_process` step 4 after `ledger:finish` with `options == nil`, and for a pass only when not owned before; SocialToast wiring next to OfferService; runner steps 104, 105, 106, 110, 111, 112 in order; KID3 TOAST_KEYS 32 keys.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1752/1752 (a+b+c).
- Studio: deferred (batch), step 112 plus the two-client real-click checks on this merged head. Not run.
