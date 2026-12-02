## 2026-12-02 CM2-PLACEBAR Placement bar layout fixes (tier M, plan `docs/plans/CM2-PLACEBAR.md`; code `02546e0`)
- Done: `UiTheme` `festiveGarlandBox`, `topIconBox`, `stockingKeyCap`, `StockingKeyCap`, new `StockingBarLayout` fields `waiting`, `garland`, `keyCap`; compact rows 60/108; `UiKit` "top" icons centred; `StockingMode` places header, reason, waiting and key cap from the layout (key cap 14 px, hidden below Rotate width 50). Reviewer: no server, save, money or remote change; no new strings; own decisions (test helper `placeBarSizes()`, stylua reformat) are minor.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1032/1032 rojo=ok (1029 + 3 new, 2 expectations updated as the plan says).
- Studio: deferred (batch); not run, so no box, `TextBounds` or probe reading is claimed. Plan steps 1-4 queued in "Studio-Test ausstehend" (desktop needs PC-22, phone PC-14).
- Bookkeeping: CM2-PLACEBAR ticked, row removed from `docs/BACKLOG_INDEX.md` (70 rows = 70 open tasks); PLACEICONS row now `ready`; `docs/PROGRESS.md` over 20 KB, so BROWSE, ONB3, ONB3 Amendment 1 and G18 moved to `docs/archive/` (`23c6cf7`).

## 2026-12-02 CM2-STORM Snowstorm every 10 min, tree sales pay 2x (tier L, plan `docs/plans/CM2-STORM.md`; code `9ce4bd4`)
- Done: `shared/Storm.lua` (pure schedule from server time), `GameConfig.Storm`, banner `StormBanner.client.lua`, storm lighting/snow/wind hooks (`LightingBlend.withStorm`, `Snow`, `Effects.setLoop`), runner step 86 `STORM_SALE`, Studio hook `stormNow`. Money path reviewed: the multiplier is decided on the server inside the company section (`CompanyStateService:stormMultiplierNow`, validated integer 1..2, no client input), the bonus is credited only after `completeReservedSale` succeeded (reservation consumed first, replay pays nothing), the Studio overrides are read only when `RunService:IsStudio()`, no new remote, no schema bump (order `stormMultiplier` optional, 1..10).
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1051/1051 rojo=ok (1032 + 19 new; the plan's "+20" was a counting slip, its table has 19 rows). Extra change `UiAssets_Test` art pieces 43 -> 44 follows from the plan's `ArtIcons.storm`.
- Step 0 (wind sound): BLOCKED, 6 candidates by allowed creators, all over 120 s; `WindSoundId` nil, the storm ships without wind (`docs/AUDIO.md`); the owner picks one later.
- Studio: BLOCKED, not run (owner's Play session in use and older than the code, Play viewport 1x1 PC-22, phones PC-14). Nothing is claimed. Steps 1-6 and the full run with `86 STORM_SALE` are queued "must run before CM2-RC8" in "Studio-Test ausstehend". Studio: deferred (batch).
- Bookkeeping: CM2-STORM ticked, row removed from `docs/BACKLOG_INDEX.md` (74 rows = 74 open tasks).

## 2026-12-02 CM2-SLIM run 14 (tier S, standing plan with Amendment 1)
- `docs/CLAUDE_BACKLOG.md` 98,523 B -> 79,027 B (under the 80 KB limit); removed text verbatim in `docs/archive/BACKLOG_DONE_2026-12-02_SLIM14.md` (30,830 B). Header lines 2 and 9 shortened (pick order UICENTER, LMFIX, PCMENU, RC8, STORMWIND kept), resolved PC entries one line each, Studio queue reduced to open items (CM2-STORM stays "must run before CM2-RC8"), done entries grouped.
- Reviewer check: open task entries 75 before and after (same IDs), index 75 rows = 75 open, all PC ids still present, every removed line found in the archive; the 8 open PC entries untouched.
- Dead-file and dead-code finds: not run this time.
- `lune run tools/check.luau`: CHECK PASS stylua=ok selene=ok tests=1051/1051 rojo=ok. Studio: not run (docs only).

## 2026-12-02 CM2-UICENTER Centred windows and HUD column anchors (tier M, plan `docs/plans/CM2-UICENTER.md` incl. amendment step 11; code `c070780`)
- Done: `UiTheme` dialog/manager centred on both axes (plaque overhang counted), tile column vertically centred (phones keep the 96 px thumbstick reserve), pills at the top-right (top margin = right margin, raised into the top-bar row where free), new `hudTextWidth`, `shortCount` (reputation >= 100,000 as K/M/B), `pillTextLayout` (titles hide when they do not fit); `UiController.layoutPill` and reputation text use them; `supplierCentreLayout` stacks below 786 px on big screens.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1057/1057 rojo=ok (1051 + 6 new); `lune run tests/tools/ui_scan.luau` 0 hits. Line endings: index and working copy LF, no whole-file rewrite.
- Studio: deferred (batch). Not run; U1 (desktop, after PC-22) and U2 (phones, PC-14) queued in "Studio-Test ausstehend". Nothing is claimed.
- Bookkeeping: ticked, row removed from `docs/BACKLOG_INDEX.md` (75 rows), CM2-LMFIX now `ready`.

## 2026-12-02 CM2-BREAKART part (a) Break area model (MODEL, art lane, plan `docs/plans/CM2-BREAKART.md`; model `0a9ef22`)
- Done: original model `Props/BreakCampfire` (cm2 kit, tier A, 2026-12-02): ground patch, 10-stone ring, 4-log teepee, `Embers` mound, two plank benches, log stool; `.rbxm`, asset.json (version 2, upload id 117017445235487), previews `BreakCampfire.png` and `_front.png`.
- Budget 1786 tris / 9 MeshParts (limit 2400 / 9); `Embers` MeshPart, `ArtRoot` attachment `Stool`, 4 colliders, footprint 7.45 x 7.24 (within +-3.95). Deviations: stones 0.92 wide (10 stones, gaps <= 0.12), extra heartwood disc on the stool top. Self-review 7/7, renders compared with the quality reference by the reviewer: clear silhouette, readable planks and end grain.
- Checks: `art.luau verify release.rbxlx` 68 integrated / 0 pending / 0 failed (modeler); `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1057/1057 rojo=ok (reviewer rerun, count unchanged). Upload done (PC-2 key).
- Studio: not run (no code; part (b) wiring open, Studio in the batch queue then). Before: white pad, grey disc, three logs.

## 2026-12-02 CM2-LMFIX Lot Manager cash pill, tab text, loading line, first card (tier M, plan `docs/plans/CM2-LMFIX.md`; code `f1fa3dc`)
- Done: `UiTheme` `Colors.TabGold`, `ManagerCash`, `managerCashLayout` (pill hugs icon + value, right-aligned in the header slot), compact `cashWidth` 110 -> 140; `LotManager` cash pill (Frame, badge, value; re-laid out on layout and on text change), selected tab fill `TabGold` (no outline); `SupplierTab` status starts empty and hidden, `CanvasPosition` reset on mode change, loading render and tab shown.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1060/1060 rojo=ok (1057 + 3 new); `lune run tests/tools/ui_scan.luau` 0 hits. Backlog (a)-(d) proven headless; no save, money or remote change.
- Note: criterion (b)'s 12 px phone tab text does not apply, phone tabs stay icon-only (22a3c).
- Studio: deferred (batch). Not run; L1 (desktop, PC-22) and L2 (phone, PC-14) queued in "Studio-Test ausstehend". Nothing is claimed.
- Bookkeeping: ticked, row removed from `docs/BACKLOG_INDEX.md` (74 rows), CM2-PCMENU now `ready`.

