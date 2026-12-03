## 2026-12-02 CM2-DECO2a Decor models batch a (Gift Pile, Snowy Bench, Firewood Stack) (art lane)
- Models `Decor/MarketGiftPile` (904 tris), `MarketSnowyBench` (736), `MarketFirewoodStack` (1412), 8 MeshParts each, tier A, budgets 1800/1600/2000; uploaded (74726827112259 / 93514196972275 / 79191410914264). Provenance: original, cm2 kit. Files: `assets/art/source/Decor/<id>/`, `assets/art/rbxm/Decor/<id>.rbxm`, previews `assets/art/previews/Decor/<id>.png` and `_front.png`, `docs/MODEL_INTEGRATION.md` "Decor art (CM2-DECO2a)".
- Bounds read back from each `.rbxm` inside the envelopes (4x4x3, 6x3x4, 5x3x4); `Collider_Body` and `ArtRoot` present; modeler self-review 7/7 tier A; previews reviewed against `docs/art/quality-reference/`.
- Deviations (modeler): bow rotation, stripe offset 0.02, posts 3.1/3.42, lantern hook + open frame.
- Evidence: `art.luau verify` 75 integrated / 0 pending / 0 failed (reviewer re-ran on a fresh Rojo build); `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1147/1147 rojo=ok (no code references the models; count includes the uncommitted NET1 work in the tree).
- Studio: deferred (batch); look check on a lot runs in DECO3's playtest. Backlog: status line added, dependency relaxed to the DECO1 envelopes, "Studio-Test ausstehend" entry and index updated.

## 2026-12-02 CM2-NET1 Manual netting machine and the net-before-car flow (tier L, plan `docs/plans/CM2-NET1.md` incl. Amendments 1 and 2; code `3e43d2d`)
- Change: schema 26 (open orders migrate as netted/manual, `netHintDone`, `BusinessState.clearNettingBox` returns trees to the bay or refunds at wholesale), `Order.Net` (payload `{orderNumber}`, hold lock `CompanyNetting`, `NotNetted` on load, +15 s allowance), `NettingMachine` with `NetTree` prompt and `NetHint`, net look (squeezed tree + `TreeNet`/`NetOverlay`), Lot Worker nets on the way to the car, keep-clear box `Netting`.
- Evidence: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1147/1147 rojo=ok (plan expected 1147); `ui_scan` 0 (implementer).
- Studio (playtester, Edit mode, Rojo synced): full `steps=91 pass=91 fail=0 seconds=1164`, soak 8/8 PASS, smoke + 88, 89 15/15; 88 `NET_FLOW` ("netted (width 2.82 -> 1.49) and loaded with 5 stars") and 89 `NET_REJOIN` PASS; `MachineBusy`, `NotNetted`, `OutOfReach`, `HoldRequired` seen; machine at lot (36,3) on normal and mirrored plots, keep-clear on all six plots PASS.
- Reviewer read the migration, lock, validation, remote path and Studio-only hooks (`prompt net`, `netBusy`, behind StudioTestService): no findings. Own decisions accepted in Amendment 2 (collider `Collider_Body` as `MachineBase`, `TEST_HOLDER` -999999, hint set in `syncPlotWorld`/`clearPlotVisuals`).
- Not run: world screenshots (3D capture black), phone look (PC-14); queued as "CM2-NET1" in "Studio-Test ausstehend". Pushed to `main` (the owner lifted the RC8 hold 2026-12-02; the plan's wip-branch note is void).

## 2026-12-03 CM2-DECO2b Decor models batch b (Ice-Skate Sign, Santa Mailbox, Lantern Row) (art lane, plan `docs/plans/CM2-DECO2b.md`; art commit `6d087c8`)
- Models (original, cm2 kit, tier A): `Decor/MarketSkateSign` 620 tris / 9 MP (budget 1400), `Decor/MarketSantaMailbox` 656 / 9 (1400), `Decor/MarketLanternRow` 2816 / 8 (3000); bounds inside the envelopes, `ArtRoot` + `Collider_Body`, uploaded (ids in MODEL_INTEGRATION "Decor art (CM2-DECO2b)"); self-review 7/7; the skate picture reads as two skates in `_front.png`; previews reviewed against the quality reference.
- Deviations (modeler): mailbox snow as three slabs (top 5.25), lantern row 7 balls r 0.22 per span, string-light bulbs merged into `Glow`.
- Evidence: `art.luau verify release.rbxlx` 78 integrated / 0 pending / 0 failed (re-run by reviewer); `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1147/1147 rojo=ok; no `src/` or `tests/` file references the models.
- Studio: not run (art only; look check on a lot in DECO3's playtest, queued in "Studio-Test ausstehend"). Backlog: DECO2 stays open for 2c, status line added, index updated.

## 2026-12-02 CM2-ONB6WIN Welcome-gift window follows the moved ad (tier L, plan `docs/plans/CM2-ONB6WIN.md`; code `a7360d3`)
- Change: `GameConfig.WelcomeGift.StartUtc` 1796587200 (2026-12-06 20:00 UTC, inclusive) and `EndUtc` 1796889600 (2026-12-10 08:00 UTC, exclusive); the diff of `GameConfig.lua` is only these two lines. Tests (`WelcomeGift_Test`, `SaveProfile_Test`), Playtest step 87 constants and a dated note in the ONB6 plan follow; `grep -rn "1796414400\|1796414399" src tests` is empty.
- Evidence: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1147/1147 rojo=ok (plan: delta 0, 1147); `ui_scan` 0 (implementer).
- Studio (playtester, Rojo synced, 38705 B): smoke `steps=14 pass=14 fail=0`; step 87 PASS (start +1 AdventSnowman at activation, cash and reputation unchanged, AlreadyGranted, kept once across rejoin, end and start - 1 NotEligible).
- Queue: the CM2-ONB6 trigger in "Studio-Test ausstehend" is now `welcomeGiftFirstJoin {at=1796587200}`. Backlog ticked, index row removed and renumbered (66 rows).

