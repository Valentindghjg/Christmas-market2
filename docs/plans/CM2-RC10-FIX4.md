# CM2-RC10-FIX4 — Soak HandsFull and Get cash over the Sell back toggle

Written by `planner` (Opus 5.5) on `main` 5d920349, branch `wip/CM2-RC10-FIX4`. Two RC10 release blockers; feature freeze, fixes only.

## Goal
(1) Step `03 SOAK_REALTIME` no longer fails with `Stock.Place failed: HandsFull`. (2) "Get cash" never covers a Lot Manager control, so the Sell back toggle gets its own click.

## Source of truth
CM2-SHOPAPPEAL-a (h), CM2-POLISH A2 F3 and A3, CM2-CHECKOUTCARRY, FULLFIX Amendment 1 (`ctx.releaseHeld()` before step 102 places). Base-chat ruling 2026-12-06: a caught click is a functional bug.

## Causes
1. `Steps/Soak.lua` step 03 tick order: `stockAndPlace` (both companies), …, `servePlayerOrders()`, `serveCounter()`. A `served` checkout puts the sold tree in R's hands (CHECKOUTCARRY); it is loaded only by the next tick's `servePlayerOrders`, but the next tick's `stockAndPlace(R)` runs first, so `placeOne` → `Stock.Place` answers `HandsFull`. A load that misses also leaves the tree held. The game is correct.
   Player side checked: `StockingMode.client.lua` `errorText` maps `HandsFull` through `Stocking.ErrorKeys` to `handsFull` ("Your hands are full" / "Du hast die Hände voll") in the placing bar result. Not silent, so no player-facing change.
2. `UiTheme.getCashBox(m)` places Get cash under the toast row (1919x1080: 889,142 140x44) on its own ScreenGui above every panel, with no knowledge of open windows. The Lot Manager (1600x912, centred) puts the Supplier action row (Buy | Sell back) right there; Decor (1280x720: frame 360,34 560x592; phone 666x374: 100,30) is hit the same way.

## Implementer tier
Tier: S. Reason: client layout plus a Studio test step; no save, money, purchase or remote change.

## Skill checks
- roblox-gui: no interactive element may cover another's tap area; keep 44 px touch height; check phone 666x374 first.
- roblox-input: the button must stay reachable by mouse, touch and gamepad (UiKit.button already is).
- Player text only through `Localization.lua` keys (no new text here).

## Files
| File | Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `getCashBox(m, modal)` |
| `src/client/OfferPopup.client.lua` | Change | pass the held modal, re-place on modal change |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | +1 case |
| `tests/studio/Playtest/Steps/Soak.lua` | Change | release and load before placing |

## Steps
1. `UiTheme.getCashBox(m: Metrics, modal: string?): Box?` (update its comment):
   - `modal == nil`: today's body, unchanged.
   - `modal == "LotManager"`: `manager = UiTheme.hudLayout(m, 0).manager`, `L = UiTheme.managerLayout(m, manager)`; return nil when `L.company == nil` or `L.company.w < 140`; else `box(manager.x + L.padding + L.company.x + L.company.w - 140, manager.y + L.padding + L.company.y, 140, 44)` (right end of the header's company-name slot, left of the cash pill; covers only the name label for `getCashSeconds`); nil when not `UiTheme.inside(...)`.
   - any other string: nil (hidden while that window is open; shows again if its 6 s still run after it closes).
2. `OfferPopup.client.lua`: add `local getCashMetrics: UiTheme.Metrics? = nil` and
   `local function placeGetCash()`: `getCashBox = if getCashMetrics then UiTheme.getCashBox(getCashMetrics, UiKit.heldModal() or (if UiKit.baseLayerOpen() then "Base" else nil)) else nil`, then `updateGetCash()`. In `UiKit.onLayout`, replace the two Get cash lines with `getCashMetrics = m` and `placeGetCash()`. After the `UiKit.onShortfall` block add `UiKit.onModalsChanged(placeGetCash)`. Nothing else changes (art, inset, timer, `requestShop("Cash")`).
3. `Soak.lua` step 03: add `local releaseHeld = ctx.releaseHeld` to the locals. (a) First line of `stockAndPlace`: `if userId == R.userId then releaseHeld() end`. (b) In the tick loop, right after `local result = serveCounter()`: `if result == "served" then servePlayerOrders() end` (loads the sold tree at once, so sales still count). Add to the header comment: "CM2-RC10-FIX4: R's held tree is loaded after each counter sale and released before each placement."

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| `UiTheme_Test.lua` | "Get cash docks in the Lot Manager header (CM2-RC10-FIX4)" | for each size in `MATRIX` plus 1919x1080 and 666x374: `getCashBox(m, "Decor")`, `"Shop"` and `"Base"` are nil; `getCashBox(m, nil)` equals the old box (same x, y, w, h as `getCashBox(m)`); with `"LotManager"`: nil where `company` is nil or < 140 wide, else 140x44, inside the screen, `y == manager.y + padding`, no overlap with the screen-shifted `close`, `cash`, `title`, every `tabs` box and `body` (the tab content with the Buy / Sell back row). Non-nil at 1919x1080 and 666x374. |

Expected `lune run tools/check.luau`: **1830/1830** (1829 + 1; the soak change is Studio-only).

## Playtest (Studio, via playtester)
Run now (release blocker).
1. Smoke PASS.
2. Play, then `StudioTestHook:Invoke("runPlaytest", {mode="soak", minutes=10})` → `SUMMARY mode=soak … fail=0`; 03 detail shows `served` ≥ 1, no `HandsFull`.
3. Desktop 1920x1080, cash 10, Lot Manager → Supplier: tap the suggested-order button → "Not enough cash"; Get cash shows in the header left of the cash pill (record its GUI box; must not overlap the Buy / Sell back row). Real click on the Sell back toggle (also at GUI 910,162) → the toggle switches, the Lot Manager stays open. Repeat, then real click Get cash itself → Shop opens on Cash.
4. Same on phone 666x374 (emulator): Get cash in the header between title and cash pill, Sell back toggles, Get cash opens Cash.
5. Decor shop with too little cash: Get cash does not show over the window; closing within 6 s shows it under the toast row.

## Acceptance
- Check green at 1830/1830; soak PASS; steps 3-5 PASS on both screens.
- No other UI moves; Get cash outside windows is unchanged (old test case still green).

## Out of scope
A clearer `handsFull` text (not silent today; post-ad polish if wanted), any other Get cash spot, the Shortfall offer pop-up.
