# Progress log archive: CM2-G9c, CM2-SHOPVIS, CM2-35b (2026-12-03)

## 2026-12-03 CM2-G9c Lot Manager at the HQ computer, lane 2 (tier L, plan `docs/plans/CM2-G9c.md` + Amendment 1; code in the commit titled "(CM2-G9c)")
- Added `LotManagerJob` (pure cart rule), `CompanyStateService:staffOrderTrees` (company cash spent inside the critical section via `BusinessState.placeCart`, order ID `lotmanager:<revision>:<clock>`, `DuplicateOrder` dedupe, no spend without free bay, stock, storage or cash), the Lot Manager FSM in `StaffNpcService` (door, desk, order every 20 s while bays + open orders hold < 6 trees, rest when tired), `StaffNpcWorld:computerStand`, `LotManager` in `Staff.WorkingRoles`, `GameConfig.LotManagerJob`. No schema bump, no new remote.
- Check (reviewer rerun): `CHECK PASS stylua=ok selene=ok tests=1340/1340 rojo=ok` after the rebase onto CM2-35a (before it 1318/1318 = 1310 + 8 new tests); implementer ui_scan 0.
- Studio: not run (lane 2, headless only); step `98 LOT_MANAGER`, the Employees-card client check and the step 58 regression are queued in "Studio-Test ausstehend" (run before RC10, money path).
- Own decisions of the implementer (all minor): `StaffNpcWorld` reads `GameConfig.LotManagerJob.DeskOffset`; step 98 details (SellBack per species/size, raycast feet check, `GetPartBoundsInBox` limited to the HQ, `pauseCustomers false` last). Plan fix: step number 96 -> 98 in the plan text (A2). Docs: GAME_DESIGN Lot Manager bullet, TEST_PLAN, DECISION_LOG, backlog ticked, index row removed and renumbered.

## 2026-12-03 CM2-SHOPVIS Robux shop with picture cards and honest value badges, lane 2 (tier M, plan `docs/plans/CM2-SHOPVIS.md` + Amendment 1)
- Added `ShopView` (pure: tabs Starter, Passes, Cash, Boosts, Soon; bonus 22/26/37/45 % and Best value computed from `ShopConfig`; Starter multiple 6; pictures with icon fallback; card layout) and rebuilt `ShopPanel.client.lua` (grid of picture cards, Starter hero, gold Owned, Coming soon tab, at most 2 viewports, none on compact or reduced motion; Amendment 1: grid in its own `Grid` frame, status line above it). 15 en/de keys; no strike-through or fake discount.
- Not touched: `ShopConfig.lua`, `src/server` (`git diff main` empty), no new remote or action.
- Checks (reviewer, after rebase onto main 90c729f): `CHECK PASS stylua=ok selene=ok tests=1349/1349 rojo=ok` (1340 + 9 `ShopView_Test`); ui_scan 0, the new rule "listStatus under a UIGridLayout" hit the pre-fix code once (implementer).
- Studio: deferred (batch); plan steps 1-5 incl. Amendment 1 loading/error check and phone 666x374 queued in "Studio-Test ausstehend". Batch 6 art (`icon_sheet_6.png`) not delivered: icon fallback ships.
- Own decisions of the implementer (all minor, accepted by the planner): content width minus `ClipInset`, ribbon top-right, OneTime red, perk 2 lines desktop / 1 compact, `ShineBand` overlay, `ListWell` wells, Soon cards always shown, `close()` clears rows, grid size via `fromScale` for selene.

## 2026-12-03 CM2-35b Analytics tab with chart, best sellers, more stats and lot appeal, lane 2 (tier M, plan `docs/plans/CM2-35b.md`)
- `LotStatsView.analytics` now reads `analytics.stats` (six cards: on lot, total sold, sold today, avg price today, daily and total revenue); new pure `LotStatsView.charts` (bars per game day for Today / 7 days / All time, top-5 sellers, More stats, Lot appeal) and `chartsLayout`; new `AnalyticsCharts` (pooled instances) hooked in through `StatGrid` `extra`; Studio hook `analyticsdiff`. 21 en/de keys (2 edited). Bar chart instead of the reference line chart is PROVISIONAL.
- Not touched: `src/server`, Protocol, UiTheme, UiController, `run.luau`; no `context.request(` in the tab files.
- Checks (reviewer): `CHECK PASS stylua=ok selene=ok tests=1346/1346 rojo=ok` on base 90c729f (1340 + 6 new; 2 rewritten); after rebase onto main with SHOPVIS `tests=1355/1355`; implementer ui_scan 0.
- Studio: deferred (batch); plan playtest steps 1-3 and the phone 666x374 check queued in "Studio-Test ausstehend".
- Own decisions of the implementer (all minor): more than 7 bars show labels only first and last, row and card ids as listed, `Charts`/`ChartsLayout`/`Box` types in `LotStatsView`, integer bar boxes, ZIndex 2/3/4, `analyticsdiff` strings built from `summary.analytics` directly, local `TabContext` type.

