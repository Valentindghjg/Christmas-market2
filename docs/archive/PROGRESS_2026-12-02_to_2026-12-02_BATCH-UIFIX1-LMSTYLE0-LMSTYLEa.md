## 2026-12-02 Studio batch, desktop readings (Studio Edit, Rojo synced, viewport 1564x730; docs only)
- Smoke 13/13 PASS. No code change; no headless check run (docs only).
- PASS desktop: CM2-UIHALF (Rail 146x224, tiles 64x72, Gamepass 134x52, Hud 160x153, tap areas = tiles, probe 0, ShopButtonTap opens ShopPanel; 1024x710 BLOCKED, viewport fixed); CM2-ONB6 toast text (279x15 in 460x44; capture BLOCKED); CM2-PRICEFIT (AutoPricing 324x44, probe 0); CM2-UIREF-ICONS/ICONSb/2/3 partly (skins 120/120, HUD icons visible; per-plan art list not run).
- FAIL (entries kept, fix task follows): CM2-PCMENU `TitlePlaque` y 194, 44 px tall, tray top 216, so it overlaps the tray by 22 px (rest PASS); CM2-LMFIX cash pill to close button 28 px, expected 6, first card 120 px below the list top (rest PASS); CM2-UICENTER `ManagerCash` top 28 (expected 20+-4), panel centre Y 347 vs 365 (diff 18 > 8), plaque overlap as PCMENU.
- BLOCKED (kept): NOLAYOUT 3-4, PLACEBAR, PLAQUE, BREAKART, STORM step 6, HQART1-4, VIBE5 B1-B3, UICLIP, RAILSKIN, SAVESTAT, UIREF-HUD (1), ONB3B, UIREF-LM/LMb/LMc desktop, G18/G18S (PC-24); phone entries untouched (PC-14). Reasons: no hook for "bay with delivered trees" or PlotPicker, no window-size emulation, MCP keys, world captures render black.
- Owner note: the batch left a test save "Toast Check" in the owner's Studio profile and the ONB6 guard set.

## 2026-12-02 CM2-UIFIX1 Lot Manager cash pill vs corner close, desktop readings again (tier M, plan `docs/plans/CM2-UIFIX1.md`; code `f51d42e`)
- Done: `UiTheme.cornerCloseBox` and `MANAGER_CLOSE_GAP` 6, desktop `managerLayout` close and cash from it, `UiKit.cornerClose` uses the shared box (phones unchanged); 3 new headless tests, 1920x1022 expectations updated. No own decisions.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1090/1090 rojo=ok (1087 + 3); `lune run tests/tools/ui_scan.luau` 0 hits.
- Studio (Edit, Rojo synced, viewport 1564x730, gui 1564x672 under a 58 px top bar): smoke 13/13 PASS. R1 PASS (`ComputerTray` 568,216 428x262, plaque y 194 = intended straddle, gaps 194/194). R2 PASS (`ManagerCash` right 1510 = close 1516 - 6, no overlap, first card 120 below the list top, `CanvasPosition.Y` 0). R3 Lot Manager PASS (12,12 1540x648, gaps 12/12), probe 0.
- PARTIAL, queued: R3 on-screen gaps of Quest and Advent (frames read while hidden match 522,58,520,577 and 502,67,560,560), HUD top 20 +-4 and Rail centre with every window closed (the manager could not be closed via MCP or hook).
- Bookkeeping: ticked; index row 1 removed (75 rows); queue entries PCMENU, LMFIX, UICENTER keep their phone parts; new UIFIX1 queue entry; DECISION_LOG "RC8 without G18S" and the UIFIX1 causes committed with it; PROGRESS older entries archived.

## 2026-12-02 CM2-LMSTYLE-0 Shared Lot Manager tab layout from the Tree Supplier (tier M, plan `docs/plans/CM2-LMSTYLE-0.md`; code `ad3ef11`)
- Done: `TabLayout.lua` (builders and apply functions), `UiTheme.tabFrameLayout/tabListLayout/tabRowLayout/tabSummaryLayout` with `supplier*` as wrappers, SupplierTab builds through TabLayout; no visual change intended. Own decision: local rename `summaryParts`.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1093/1093 rojo=ok (plan 1090 was written before UIFIX1's +3; +3 new here); `lune run tests/tools/ui_scan.luau` 0 hits. Pins at 1565x730 and 844x390 hold.
- Reviewer fix: the headless source check was satisfied by a comment in TabLayout; it now requires `UiTheme.tabFrameLayout(` and `UiTheme.tabRowLayout(` calls in SupplierTab and `UiTheme.tabSummaryLayout(` in TabLayout.
- Studio: deferred (batch); queue entry CM2-LMSTYLE-0 (desktop 1564x730 buy, sell, "i" screenshots, one order; phones PC-14). Not run.
- Bookkeeping: ticked; index row 11 removed (74 rows), CM2-LMSTYLE-a now `ready`.

## 2026-12-02 CM2-LMSTYLE-a Pricing tab in the Tree Supplier style (tier M, plan `docs/plans/CM2-LMSTYLE-a.md`; code `ab90e30`)
- Done: `UiTheme.pricingRowLayout`, `PricingView.requestSetPrice/requestAuto`, 3 Localization keys (en, de), PricingTab rebuilt on TabLayout (action row, banner, one card per species with stepper, summary column, info card). Own decisions (minor): fit test leaves the `well` out of row-1 disjointness (it sits behind the controls), cards start hidden, `render(nil)` clears texts, `shown` resets scroll and closes the info card.
- Requests: diff vs HEAD shows `Pricing.SetMediumPrice {speciesId, mediumPrice}` and `Pricing.SetAuto {enabled = not (automatic == true)}` unchanged; fake-remote test and source check cover them.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1097/1097 rojo=ok (plan 1097 = 1093 + 4); `lune run tests/tools/ui_scan.luau` 0 hits. No server, Protocol or save file in the diff.
- Studio: deferred (batch); queue entry CM2-LMSTYLE-a (desktop 1564x730 screenshot, one price step, auto/manual; phones PC-14). Not run.
- Bookkeeping: ticked; index row 11 removed (73 rows), CM2-LMSTYLE-b now `ready`.

