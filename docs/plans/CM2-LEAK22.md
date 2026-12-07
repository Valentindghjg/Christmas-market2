# CM2-LEAK22 — Step 22 after 119b (and 117): open customer orders left on R's plot

Written by: `planner-high`. Implemented by: `implementer`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`. Backlog 54y2 (second ticket under this ID; the first is `docs/archive/plans/CM2-LEAK22.md`).
Rule: everything below is decided. If something is missing, the implementer stops and reports.

## Goal
Step 22 passes after 119/119b (and after 117 on `wip/CM2-EVENTVIP`); a future 22 failure names each leftover object and open order.

## Cause (test artefact, not live)
- 22 (`Support/Fixtures.lua` 378-382) polls 4 s on `plotClean` (`Support/Base.lua` 209-213): only `CustomerCar_*`, `PickupTree_*`, `LeavingCar*` in `<Plot>.CustomerOrders`. Staff, decor and NPCs have their own checks and messages, so HOTFIX4 respawn, StaffPlotGate, TUTDROP, HOTFIX5 cannot cause it.
- 119b (`Steps/StarterBoost.lua` 196-245) makes 3 sales with `visit(R.userId, 8)` (`CompanyStateService:visitForTest` 1813: open order, car plus pickup tree, alive `PickupPatienceSeconds` 120 s) and never expires them; it is the last step before 22 (`RunPlaytest.lua` 418-428). All other `visit` steps (Storm 108, ShopValue 138, Shop, Season, Reviews, Rebirth, Netting, Checkout) use `ctx.withNpcCleanup`.
- `wip/CM2-EVENTVIP` step 117 (`Steps/EventVip.lua` 184): same, 3 `visit` sales, no wrap.
- Not flaky: 22 fails whenever 119b passes its first sale. BATCH7 run 1 passed 22 because 119b failed early. 23 CLEANUP expires the orders, so nothing was left to see.
- Live: no. Live orders expire after 120 s; a leaving player's plot is cleared by `clearPlotVisuals` (`main.server.lua` 1674-1681, `syncCustomerOrders(plotId, nil, nil)`); staff respawn needs a hired role on a gated plot. No hotfix.

## Implementer tier
Tier: S. Reason: runner and step files only, existing `withNpcCleanup` pattern, no `src/` change.

## Skill checks
- collaboration-mode: done means verified; report each Studio SUMMARY line; never claim an unrun run.
- tooling: `tools/check.luau` gates on the parsed test count; stylua check mode; selene clean.

## Files
| File | Change |
|---|---|
| `tests/studio/Playtest/Steps/StarterBoost.lua` | wrap 119b |
| `tests/studio/Playtest/RunPlaytest.lua` | `describeLeftovers`, ctx field |
| `tests/studio/Playtest/Support/Base.lua` | `orderLeftovers` |
| `tests/studio/Playtest/Support/Fixtures.lua` | 22 failure detail |
| `tests/studio/Cases/Playtest_Test.lua` | 1 test |
| `docs/TEST_PLAN.md` | 1 sentence |

## Steps
1. StarterBoost.lua: `addStep("119b", "NEWCOMER_X2", { "119" }, ctx.withNpcCleanup(function(): string ... end))`, inner function unchanged. Header comment line: `-- 119b ends with withNpcCleanup: its open orders expire before 22 (CM2-LEAK22).`
2. RunPlaytest.lua after `describeVisits`: `function RunPlaytest.describeLeftovers(entries: { any }): string`; `"none"` when empty; else the first 6 as `string.format("%s %s %s #%s", tostring(e.plotId), tostring(e.name), tostring(e.className), tostring(e.orderNumber))` joined `"; "`, plus `string.format(" +%d more", #entries - 6)` when longer. In `execute`, next to `ctx.describeVisits`: `ctx.describeLeftovers = RunPlaytest.describeLeftovers`.
3. Base.lua after `plotClean`: `local function orderLeftovers(plotId: string?): { any }`: one `{ plotId, name = child.Name, className = child.ClassName, orderNumber = child:GetAttribute("OrderNumber") }` per child of `ordersFolder(plotId)` with one of the three `plotClean` prefixes; `{}` without folder. `ctx.orderLeftovers = orderLeftovers`.
4. Fixtures.lua `leakCheck`: poll unchanged; when it fails, the check message is `string.format("plot objects left over (R or S): %s | R open orders: %s | S open orders: %s", objects, openOrders(R.userId), openOrders(S.userId))`. `objects` = `describeLeftovers` over R's then S's `orderLeftovers` in one list. Local `openOrders(userId)`: `snap(userId)`; per `customerOrders` row `"#<orderNumber> <n>s"`, n = `math.floor(row.expiresAt - snapshot.clock)` or `"?"` if either is not a number; joined `", "`; `"none"` if empty.
5. TEST_PLAN.md: after `22 names each live customer (visit, plot, state, number, history)` add `; a leftover order object fails 22 with each object (plot, name, class, order number) and both users' open orders with seconds to expiry`.
6. 117 is fixed on its own branch: `docs/plans/CM2-EVENTVIP.md` Amendment 2.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| `Playtest_Test.lua` | "describeLeftovers names each leftover order object" | `{}` → `"none"`; `{plotId="Plot_01", name="CustomerCar_7", className="Model", orderNumber=7}` → `"Plot_01 CustomerCar_7 Model #7"`; nil orderNumber ends `"#nil"`; 8 entries: has `" +2 more"` and the 6th name, not the 7th |

## Playtest (Studio)
No pre-fix probe (cause read from code; the new detail is the probe).
1. Rojo synced to this checkout; R on "Playtest A".
2. `runPlaytest {mode="smoke", only={"119","119b"}}` twice: fail=0; 22 PASS; 119b PASS.
3. `runPlaytest {mode="smoke"}`: fail=0.
4. Any 22 FAIL: report the full detail line; no reruns to get green.

## Acceptance
- `lune run tools/check.luau`: stylua, selene, headless 1880/1880, rojo build.
- The 3 Studio runs pass with 22 PASS. PROGRESS "CM2-LEAK22 (second ticket)": cause in two sentences, not live. Backlog 54y2 ticked; "5 times in a row" replaced by these runs (deterministic cause).

## Out of scope
`src/`; EVENTVIP code; a longer 22 poll or cleanup inside 22 (would hide real leaks).
