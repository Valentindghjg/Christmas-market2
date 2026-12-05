# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).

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

## 2026-12-05 CM2-RECEIPTCAP merged to main (reviewer, tier L, Studio PASS)
- Merge of `wip/CM2-RECEIPTCAP` (6cb2e3b, based on 7e1058c, trivial merge). `lune run tools/check.luau` on `main`: CHECK PASS (stylua, selene, rojo ok), tests 1577/1577.
- Studio (playtester, wip @ 6cb2e3b, hooks only): `SUMMARY mode=smoke steps=19 pass=19 fail=0 result=PASS` (02a, 03, 51, 51r, 52, 53, 102, 102r). Cash Rush 21600 + receipt = 23395 granted; at 57600 `NotProcessedYet` with boost, revision, cash and receipts unchanged, ledger pending, toast `shopReceiptWaitBoost` once; after `shopClearBoosts` the replay is granted once, a second replay is a no-op. VIP 20 -> `NotProcessedYet` + toast, 19 -> 20, replay no-op. 2 concurrent receipts both granted (VIP and boost). Cash packs, StarterPack, BoostRested unchanged; rejoin keeps 57600; `shopSetBoost` 57601 refused with BadArgument.
- BLOCKED: the red toast badge look (no rendering): in the RC10 live check (8). Roll-forward only (older build clamps boosts over 21600 s on load): noted in RC10 (f) and RELEASE_CHECKLIST B6b.

## 2026-12-05 CM2-RECEIPTCAP committed on wip/CM2-RECEIPTCAP (reviewer, tier L, Studio pending; not merged to main)
- Base `origin/main` 7e1058c. `lune run tools/check.luau`: CHECK PASS (stylua, selene, rojo ok), tests 1577/1577 (1570 + 7 as planned).
- Reviewed: `Purchases.fits` runs after `hasReceipt` and before any write; a refused receipt writes nothing (no save, no revision, ledger stays pending, `NotProcessedYet`, toast via `onRefused`). `apply` has no `math.min` left; BoostCashX2 grants in full up to `BoostHardCapSeconds` 57600 (validator and `normalize` bound; an old save <= 21600 loads); VIP refuses at 20 pending, +1 below; `grantReward` never lowers a paid boost. Cash, StarterPack, BoostRested and idempotency unchanged; schema 29; Studio hooks only in `StudioTestService`; toasts 7 and 6 words (en/de), error style in `WorldLabels`.
- Studio: not run (no Studio in this review). Queued in "Studio-Test ausstehend": smoke plus 51, 51r, 52, 53, 102, 102r before the merge.

## 2026-12-05 CM2-DECORECON-ID nine premium decor product IDs entered (reviewer, `wip/CM2-DECORECON-b`; not on `main`)
- IDs entered on wip; main merge waits for the owner's direct confirmation in the hasseln session; Studio 51c/53/51/91/100 + GetProductInfo pending.
- `ShopConfig.CREATED_IDS`: the 9 PC-44 IDs (byte-checked against the owner's list); the other 6 products stay 0, ComingSoon, never prompted. No other `src/` change; the receipt path (DECORECON-b, A2 full-crate refusal) is untouched.
- Tests adapted: ShopConfig, MonetizationService, ShopView, OfferRotation; Playtest step 51c (4) expects ok + one prompt, step 53 expects 22 live / 6 ComingSoon (probe: TreeFrostcrown), counting only its own prompts.
- `lune run tools/check.luau`: CHECK PASS stylua ok, selene ok, tests 1578/1578, rojo ok. Studio: not run (deferred, queue "Studio-Test ausstehend").

## 2026-12-05 CM2-DECORECON-m L1 nine premium decor models uploaded, PC-50 done (reviewer/docs, `wip/CM2-DECORECON-b`; post-ad, not on `main`)
- Owner uploaded the 9 models (`art.luau build`): 9 `asset.json` with `upload.modelAssetId` and `"version": 2`, 9 `.rbxm` in `assets/art/rbxm/Decor/`; IDs in MODEL_INTEGRATION "Decor art (CM2-DECORECON-m)".
- `rojo build release.project.json` + `lune run tools/art/art.luau verify release.rbxlx`: 146 integrated, 0 pending, 0 failed (was 137 integrated, 9 pending). `lune run tools/check.luau`: CHECK PASS stylua ok, selene ok, tests 1578/1578, rojo ok.
- PC-50 moved to Erledigt; index rows 16 and 17 updated. Studio: not run (deferred, queue "Studio-Test ausstehend": step 51c and the visual check of the 9 Robux cells; the models now exist). Studio: deferred (batch).

## 2026-12-05 CM2-DECORECON-b Amendment 2 full crate keeps a paid receipt pending (reviewer, `wip/CM2-DECORECON-b`; tier L, post-ad, not on `main`)
- Reviewed against Amendment 2 and the A2 text ruling: `Purchases.refusal` (`DecorFull` at crate 999, premium decor only) is checked in `grantPurchase` after `hasReceipt` (a granted receipt stays granted), before `apply`; a refusal writes no receipt, no revision, no dirty flag and no save, so `_process` returns NotProcessedYet and the ledger entry stays `pending` (a retry re-binds the same save without a write). No loop in our code; the Other/peek-Free move to a save with room is unchanged. Schema stays 29, all product IDs stay 0.
- `onRefused` hook tells the buyer with `shopDecorFullPending` (en/de, 8 words, error toast key). Closes the lost-Robux finding of the entry below.
- `lune run tools/check.luau`: CHECK PASS stylua ok, selene ok, tests 1578/1578, rojo ok. Studio: not run (headless-only edge; the earlier deferral stands).

## 2026-12-05 CM2-DECORECON-b Robux decor grant into the crate (reviewer, `wip/CM2-DECORECON-b`; tier L, post-ad, not on `main`)
- Reviewed against `docs/plans/CM2-DECORECON-b.md` + Amendment 1: grant only through `Purchases.apply` inside `grantPurchase` (one receipt record per PurchaseId, replay grants nothing), crate capped at `Advent.DecorMaxCount`, prompt refusals `ComingSoon` (ID 0, all 9) then `DecorFull`, no schema change (29), no product created, no Studio gate outside hook paths; the shop cell appears only when the model exists.
- Finding (plan-decided, not a blocker): a receipt that arrives while the crate is already full consumes the receipt with `decor` 0 (a race after the prompt check); the plan accepts it, a follow-up could refund via NotProcessedYet. Matters only after PC-44 and CM2-DECORECON-ID.
- `lune run tools/check.luau`: CHECK PASS stylua ok, selene ok, tests 1576/1576, rojo ok. Merge of origin/main 7e1058c committed alone (99d4593): no markers, 55 open entries equal 55 index rows.
- Studio: not run (deferred, queue "Studio-Test ausstehend": step 51c and the visual check of the 9 Robux cells; the models are not uploaded yet, PC-50). Studio: deferred (batch).

## 2026-12-05 CM2-DECORECON-m3 three premium scene decor models built (modeler, `wip/CM2-DECORECON-b`; tier MODEL, quality A, post-ad)
- `Decor/DecorLanternBoardwalk` 3164 triangles / 9 MeshParts (budget 3200), `Decor/DecorSnowGlobe` 1776 / 9 (3000), `Decor/DecorPhotoCorner` 2116 / 10 (4000): `CM2_KIT_OK`, `art.luau export` green, bounds inside the envelopes and one `COL_Body` each (read back from the `.blend`); every shape touches the model (gap read-back, one component). Every `K.ball` names `detail` (Amendment 2). Richer than cash decor: all ≥ 1500 triangles, ≥ 9 MeshParts, `LightWarm` glow, snow, three shape levels.
- Boardwalk first build 3524 (over 3200): hidden-face bevels dropped (3396), then both named reductions (garland 5 → 4 per span, planks 16 → 12): 3164. Snow-globe crown star lowered 0.2 (floated 0.14 above the crown). Both deviations (crown star, plank start x -4.4) accepted by Amendment 3; listed in MODEL_INTEGRATION "Decor art (CM2-DECORECON-m)".
- Amendment 3 fixes, one more render round: photo-corner wall stars moved clear of the firs ((-3.2, 5.2) → (-2.3, 5.5), (3.3, 4.2) → (2.2, 4.0); front render shows all four), snow-globe light in the bow knot deleted (1796 → 1776), equator ring end segments 0.62 long inside the shell silhouette (bounds x ±2.35). Boardwalk unchanged 3164/9, photo corner 2116/10. Checklist 1-7 PASS on the new renders, previews recopied; step 6 rerun: verify 137 integrated, 9 pending, 0 failed; check PASS 1570/1570.
- Render rounds: 1 per model before Amendment 3. Checklist 1-7 PASS on `preview_34`/`preview_front` (compared with `liked-*`/`disliked-*` and the README); compared with `MarketChristmasPyramid.png` and the cash `MarketLanternRow.png`: richer, the boardwalk reads as its own model (deck, railing, hanging lanterns, pots). `_front.png`: lit boardwalk, snow globe with house and tree inside, photo backdrop with a sleigh bench. Previews copied to `assets/art/previews/Decor/`.
- `rojo build release.project.json` + `lune run tools/art/art.luau verify release.rbxlx`: 137 integrated, 9 pending (the nine premium models, BLOCKED until the owner upload), 0 failed. `lune run tools/check.luau`: PASS, tests 1570/1570.
- Not run: `art.luau build`/upload/normalize (owner batch, PC entry filed by the planner after this review), Studio (none before the upload).

## 2026-12-05 CM2-DECORECON-m2 three premium figure decor models built (modeler, `wip/CM2-DECORECON-b`; tier MODEL, quality A, post-ad)
- First build with the m2 values stopped below the 1500-triangle floor (elf 1192, Father Christmas 1012, snow maker 800 with 4 fir tiers): `K.ball` detail 1 gives 20 triangles, not 80. Planner ruling Amendment 2 (ball detail rule plus geometry); rebuilt per Amendment 2.
- `Decor/DecorWorkshopElf` 1680 triangles / 10 MeshParts (budget 2800), `Decor/DecorFatherChristmas` 1796 / 10 (3000), `Decor/DecorSnowMaker` 1824 / 9 (2600): `CM2_KIT_OK`, `art.luau export` green, bounds inside the envelopes and one `COL_Body` each (read back from the `.blend`); every shape touches the model (gap read-back, one component). Richer than cash decor: all ≥ 1500 triangles, ≥ 9 MeshParts, `LightWarm` glow, snow, three shape levels.
- Render rounds after Amendment 2: elf 1, Father Christmas 1, snow maker 2 (round 1: barrel stripe 8 → 10 sides, it showed only at the barrel corners). Checklist 1-7 PASS on `preview_34`/`preview_front` (README descriptions; the reference PNGs are not on this machine); compared with `MarketChristmasPyramid.png`: richer. Previews copied to `assets/art/previews/Decor/`.
- `rojo build release.project.json` + `lune run tools/art/art.luau verify release.rbxlx`: 137 integrated, 6 pending (the m1 and m2 models, BLOCKED until the owner upload), 0 failed. `lune run tools/check.luau`: PASS, tests 1570/1570.
- Not run: `art.luau build`/upload/normalize (owner batch, PC entry with m3), Studio (none before the upload).

## 2026-12-05 CM2-DECORECON-m1 three premium vehicle decor models built (modeler, `wip/CM2-DECORECON-b`; tier MODEL, quality A, post-ad)
- `Decor/DecorFarmTruck` 2336 triangles / 9 MeshParts (budget 3600), `Decor/DecorToyTrain` 3576 / 9 (3600), `Decor/DecorVillageExpress` 3888 / 9 (4000): `CM2_KIT_OK`, `art.luau export` green, bounds inside the envelopes (read back from the `.blend`), one `COL_Body` each. Richer than cash decor: all ≥ 1500 triangles, ≥ 8 MeshParts, `LightWarm` glow, snow, three shape levels.
- Render rounds: 2 per model. Round 1 fixed gaps from the build read-back (truck frame, express cowcatcher, roof, railing, log and track snow, chimneys, poke-through bands) and the budget (hidden inner wheel sides and hidden bevels, toy-train ties 14 → 10); round 2 lifted the truck's buried bed lights and set every wheel on the ground or rail. Deviations listed in MODEL_INTEGRATION "Decor art (CM2-DECORECON-m)". Checklist 1-7 PASS on `preview_34`/`preview_front` (descriptions in the quality README; the reference PNGs are not on this machine); compared with `MarketChristmasPyramid.png`: richer.
- `rojo build release.project.json` + `lune run tools/art/art.luau verify release.rbxlx`: 137 integrated, 3 pending (the new models, BLOCKED until the owner upload), 0 failed. `lune run tools/check.luau`: PASS, tests 1570/1570.
- Amendment 1 (planner, deviation 1 accepted): wheel rule applied to the truck too (2472 → 2336 with the stacked gift); truck stacked gold gift with red ribbon, toy-train second gift `RoofGreen` (3576 unchanged). One more render round each, checklist 1-7 PASS, previews recopied; step 6 rerun: verify 137 integrated, 3 pending, 0 failed; check PASS 1570/1570.
- Not run: `art.luau build`/upload/normalize (owner batch, PC entry with m3), Studio (none before the upload).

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

## 2026-12-05 CM2-SLIM run 21 reviewed and committed (reviewer, main; tier S, standing plan `docs/plans/CM2-SLIM.md` with Amendment 1; docs only)
- Review: only `docs/CLAUDE_BACKLOG.md` changed plus 2 new archives (`BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`, `BACKLOG_OPEN_2026-12-05_SLIM21.md`, the latter binding for the DECORPLACE, LAYOUT5 and PLACEGHOST stubs). All 59 removed lines were found verbatim in the two archives; "Für den Owner am PC", the open PC entries, CM2-RC10 and Launch order item 3 are unchanged. No DECISION_LOG entry moved (no 2026-12-03 owner entry wholly superseded).
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests=1570/1570; open tasks 54 = index rows 54. Studio: not run (docs only).
- Sizes: backlog 97,774 to 79,547 B; decision log 82,397 B unchanged (over the 60 KB budget, ruling recorded); PROGRESS 19,982 to 9,566 B (7 entries of 2026-12-04 moved to `archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md`). Read text per task (CLAUDE.md 8,062 + backlog + constant 61,440 log tail) 167,276 to 149,049 B.

## 2026-12-04 CM2-FIRSMALL-B source reviewed and committed (reviewer, branch `wip/CM2-FIRSMALL-B`, not merged; plan `docs/plans/CM2-FIRSMALL-B.md`, tier MODEL, art lane, offline only)
- Models (modeler): `Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium}`, `tree_common.py` per-size special classes (H/R 6.24/2.02 and 8.32/2.66, tiers 8/9); Large inputs unchanged. Tris/MeshParts: FF Small 950/7, FF Medium 1054/7, HS Small 1370/6, HS Medium 1456/6 (limit 1600/7), all `CM2_KIT_OK`.
- Provenance: original, cm2 kit (`tree_common.py`), 2026-12-04, source only, upload pending (owner batch after the freeze). `asset.json` version 1, upload null; no `.rbxm`, `src` or `tests` change.
- Checks: `art.luau verify` 137 integrated, 4 pending, 0 failed (modeler); `tools/check.luau` PASS, tests=1519/1519 (reviewer, branch from aad3814); modeler self-review PASS.
- Studio: not needed (model source only); upload L1 pending after the freeze.
- Task not ticked: open L1 (owner upload of 4 models after the freeze, then verify 141 integrated), L2 (merge with CM2-V2-SPT, step 64 still PASS).

## 2026-12-05 CM2-FIRSMALL-B L1 done, PC-42 uploaded by the owner (reviewer, branch `wip/CM2-FIRSMALL-B`, not merged)
- Upload: 4 models, version 2, `.rbxm` plus `upload` blocks committed (FrostcrownFir Small 131738623911380, Medium 100305465728785; HollyberrySpruce Small 88239438910010, Medium 95287043361188); IDs recorded in `docs/MODEL_INTEGRATION.md`.
- Checks: `art.luau verify release.rbxlx` 141 integrated, 0 pending, 0 failed; `tools/check.luau` PASS, tests=1519/1519.
- Studio: not run (no Studio; the models only matter once V2-SPT puts the specials on sale).
- Open: L2 (merge with CM2-V2-SPT, step 64 PASS). Backlog and index updated on this branch; the `main` PC-42 entry is removed at the merge. PROGRESS archive step (over 20 KB) left to the merge to avoid a conflict with `main`.

## 2026-12-05 CM2-DECORPLACE-BARPATH and CM2-OFFERFIX committed (reviewer, main; tier S, no plan, backlog entries; Studio-tested by the caller)
- Commits: 0d20a49 (BARPATH: DecorPlaceMode hover rule, pure helper `PlacePointer.hoverMoves`, tests; the helper file is outside the entry's file list, needed for a headless test, accepted), 16b47dd (OFFERFIX: `ModalCoordinator.outsideAction` closes "Offer", popup without garland). No schema, money, inventory or remote change.
- Check each alone: BARPATH PASS stylua, selene, rojo, tests=1602/1602; OFFERFIX (on the parent of 0d20a49) PASS tests=1602/1602; both together PASS tests=1603/1603.
- Studio (real mouse, 2026-12-05): smoke 13/13 PASS. BARPATH PASS: a sweep across the red keep-clear strip onto Place! keeps valid true, placeActive true; a real Place! click confirms ("button") at the held green spot; a real click on red moves the ghost, shows the reason and disables Place!; green to green moves; a held red follows the hover. OFFERFIX PASS: a 30 px drag keeps the popup; a real world click hides it and the ActionTiles return; "From the shop" row unclipped (TextFits true); tiles hidden while open.
- Observation (minor follow-up, not a task): OfferState stays "Shown" after `hide()` (no state is set); look at it when OfferPopup is next touched.
- Backlog: both ticked, index rows 5-6 removed (54 rows), merge chain step (0b) done; the PLACEGHOST and glow/phone items stay queued.
