# CM2-SHOPSCROLL — Shop as one scrolling list

Planner `planner` (Opus 5.5); implementer `implementer-high`; lane 2 (worktree, headless only; Studio to the batch).
Everything below is decided; anything missing: stop and report.

## Goal
The Robux shop is one vertical list with section headers Starter, Game passes, Cash, Boosts, Coming soon; the tab buttons are jump links that scroll to their header and light up for the section in view.

## Source of truth
Backlog CM2-SHOPSCROLL (owner feedback 2026-12-03); `docs/plans/CM2-SHOPVIS.md` + Amendment 1 stay binding except where replaced here.

## Implementer tier
Tier: M. Reason: client UI layout plus a scroll/highlight state machine over a pure module; no server, money, purchase or save change.

## Skill checks
- gui: phone first (666x374); jump links stay ≥ `UiTheme.MinTouch` (44); layouts own repeated layout (one `UIGridLayout` per section); UI shows catalog `state`, Buy only sends `Shop.Prompt`.
- gui: open/close 20 times: `Product_*`, `Header_*`, `Grid_*` and connections do not grow.
- input: wheel and touch scroll are the `ScrollingFrame`'s own; no new bindings.
- patterns: one `CanvasPosition` listener made once at start; one jump tween at a time (cancel the old one); effect loops still end in `endEffects`.
- performance: ≤ `Layout.maxViewports` (2) `ViewportFrame` across the whole list; none on compact or reduced motion.
- localization: headers reuse `shopCategory<id>`; no new keys, no literal player text.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/ShopView.lua` | Change | `sections`, `activeSection`, `jumpTarget`; new Layout keys |
| `src/client/ShopPanel.client.lua` | Change | Section headers and grids, jump links, highlight |
| `tests/studio/Cases/ShopView_Test.lua` | Change | +3 tests |

Untouched: `ShopConfig.lua`, `src/server`, `Localization.lua`, `UiKit`, `UiTheme`, `UiAssets`, `tests/headless/run.luau`.
Overlap with in-flight work: none by file (SHOPART6 only `UiAssets.lua`; GOALPOP `UiController/UiTheme/UiKit/QuestPanel`; PCSETICONS lot computer settings).

## Data and config (`ShopView.Layout`, PROVISIONAL, append)
`headerHeight = 30`, `compactHeaderHeight = 26`, `jumpSeconds = 0.25`.

## Steps
1. `ShopView.lua` (pure, `--!strict`):
   - `export type Section = { id: string, items: { ShopConfig.Product } }`.
   - `ShopView.sections(products): { Section }` = for each `id` of `ShopView.tabs(products)`: `{ id = id, items = ShopView.items(products, id) }` (Soon last, as in `tabs`).
   - `ShopView.activeSection(tops: { number }, y: number, maxY: number, probe: number): number`: `tops` are canvas-relative header tops in list order. `#tops == 0` → 1. If `maxY > 0 and y >= maxY - 1` → `#tops`. Else the largest `i` with `tops[i] <= y + probe`; none → 1.
   - `ShopView.jumpTarget(top: number, maxY: number): number` = `math.clamp(math.floor(top), 0, math.max(maxY, 0))`.
2. `ShopPanel.client.lua`, structure (replaces the single `Grid` of SHOPVIS Amendment 1; `listLayout` and `status` stay, status keeps LayoutOrder −1 above everything):
   - At start, for each `section` index `i` of `ShopView.sections(ShopConfig.Products)`: `TextLabel "Header_<id>"` = `textLabel(productList, "Header_" .. id, localized("shopCategory" .. id), math.min(UiTheme.Heading.textSize, height - 6))`, `LayoutOrder = 2 * i`, `Size = UDim2.new(1, 0, 0, height)` (`headerHeight`, compact `compactHeaderHeight`, set again in `applyGrid`), `Visible = false`.
   - `Frame "Grid_<id>"` (same properties as the old `Grid`: transparent, no border, `Size UDim2.fromScale(1, 0)`, `AutomaticSize` Y), `LayoutOrder = 2 * i + 1`, `Visible = false`, with its own `UIGridLayout` (CellPadding gap, Horizontal, Left, LayoutOrder sort). Keep them in `headers[id]`, `grids[id]`, `gridLayouts[id]`; keep `sectionIds` = the ids in order.
   - Delete the old `grid` frame and `gridLayout`; ui_scan stays 0.
3. `applyGrid()`: for each id, the old per-tab branch applied to `gridLayouts[id]` (Starter → hero cell, `FillDirectionMaxCells` 1; Soon → soon cell, 0; else `ShopView.columns` cards); header height and text size per `compactMode`.
4. `clearRows()`: `endEffects()`, then destroy `Product_*` frames in every `grids[id]`; set every header and grid `Visible = false`.
5. `render()`:
   - Drop the tab loop and `selected` filter; `keepY = productList.CanvasPosition.Y` before `clearRows()`.
   - After the catalog checks, for each section: build as SHOPVIS did per tab (`buildHero` / `buildSoon` / `buildCard`), `index` from 0 per section; the three build functions get a new first parameter `parent: Frame` (replaces `card.Parent = grid`). A section with ≥ 1 card sets its header and grid `Visible = true`.
   - Then `startEffects()`, then `restoreScroll(keepY)` (step 7).
6. Highlight state:
   - `local active = "Starter"`, `local pinned: string? = nil`, `local jumpTween: Tween? = nil`, `local scrollByCode = false`.
   - `setActive(id)`: `active = id`; `panel:SetAttribute("Category", id)`; each button: `BackgroundColor3` SELECTED or SAND, `UiKit.setSelected(button, id == active)`.
   - `headerTops(): ({ number }, { string })` over visible headers only: `top = header.AbsolutePosition.Y - productList.AbsolutePosition.Y + productList.CanvasPosition.Y - insetTop` (`insetTop` = `ClipInset.PaddingTop.Offset`, 0 if missing). `maxY()` = `math.max(productList.AbsoluteCanvasSize.Y - productList.AbsoluteWindowSize.Y, 0)`.
   - `updateActive()`: if `pinned` then `setActive(pinned)`, else tops/ids → `setActive(ids[ShopView.activeSection(tops, CanvasPosition.Y, maxY(), height)])` (probe = current header height; no visible header → `"Starter"`).
   - One listener at start: `productList:GetPropertyChangedSignal("CanvasPosition")` → unless `scrollByCode` or `jumpTween` is Playing: `pinned = nil`; then `updateActive()`.
7. Jumps:
   - `jumpTo(id, instant: boolean)`: header not visible → return. Cancel `jumpTween`. `target = ShopView.jumpTarget(top, maxY())`; `pinned = id`; `setActive(id)`. If `instant or calm or reducedMotion()`: `scrollByCode = true; CanvasPosition = Vector2.new(0, target); scrollByCode = false`. Else `jumpTween = TweenService:Create(productList, TweenInfo.new(viewLayout.jumpSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CanvasPosition = Vector2.new(0, target) })`, `Play()`.
   - Tab button `onActivated` → `jumpTo(id, false)` (no re-render).
   - `restoreScroll(keepY)`: `task.spawn`, capture `openToken`, `RunService.RenderStepped:Wait()`; stop if the token changed or panel hidden; if `pendingJump` → `jumpTo(pendingJump, true)`, `pendingJump = nil`; else `scrollByCode` set of `CanvasPosition = Vector2.new(0, math.min(keepY, maxY()))`; then `updateActive()`.
8. `open(category)`: `selected` is removed. `pendingJump = if category ~= nil and isTab[category] and category ~= "Starter" then category else nil`; `pinned = nil`; `CanvasPosition = Vector2.zero` (scrollByCode); `setActive(pendingJump or "Starter")`; rest unchanged. `close()`: also cancel `jumpTween`, `pendingJump = nil`.
9. `gamepassButton`: visible and `active == "Passes"` → `close()`; visible otherwise → `jumpTo("Passes", false)`; hidden → `open("Passes")`. `shopButton` unchanged.
10. `onLayout` and the `AbsoluteSize` hook unchanged in shape (`render()` on compact flip keeps the scroll via step 5; `applyGrid()` else).
11. `Tabs` attribute unchanged; file header comment: "one scrolling list with section headers; the tab buttons jump".

## Tests (headless) — `ShopView_Test.lua`, +3 (12 total)
| Test name | Asserts |
|---|---|
| sections: order and contents | ids `Starter,Passes,Cash,Boosts,Soon`; for each section its item keys equal `items(products, id)` keys; section 1 is `StarterPack` only; last section 15 items; every id has `Localization.get("en", "shopCategory" .. id) ~= "shopCategory" .. id` |
| activeSection | tops `{0, 200, 600, 900, 1100}`, probe 30: `(…, 0, 1500)` 1; `(…, 171, 1500)` 2; `(…, 169, 1500)` 1; `(…, 950, 1500)` 4; `(…, 1499, 1500)` 5; `({}, 0, 0)` 1; `(…, 0, 0)` 1 |
| jumpTarget | `(600.7, 1500)` 600; `(-4, 1500)` 0; `(1600, 1500)` 1500; `(50, -10)` 0 |
Expected: `<baseline>+3` passed of `<baseline>+3` (baseline = count on `main` at task start).

## Playtest (Studio batch, via playtester)
This run **replaces CM2-SHOPVIS steps 1-5** in "Studio-Test ausstehend" (the reviewer rewrites that line); with SHOPART6 merged it also covers its (d). Desktop 1564x730 unless stated.
1. Open: `Tabs` = `Starter,Passes,Cash,Boosts,Soon`, `Category` = `Starter`; hero first (One-time offer, `$20,000 + 750 reputation`, `6x …`, Robux price); headers in that order; screenshot.
2. Wheel-scroll top to end, no tab tap: `CanvasPosition.Y` reaches the max (±1); `Category` passes Passes, Cash, Boosts, ends `Soon`; its button lit.
3. Cash: +22/26/37/45 %, Mountain Best value, pictures grow; Passes: Our pick on Cash x2; `shopPasses {PassCashX2}` → gold Owned, inactive, scroll kept (±1) after the refetch.
4. Coming soon: 15 small cards, no price, ≤ 2 `Viewport` in the whole panel, turning on desktop.
5. From the top tap `Category_Boosts`: `Category` = `Boosts` at once; within 0.3 s `Header_Boosts` at the list top (or max scroll); `Category_Starter` → 0. Close; the HUD game-pass tile opens at `Header_Passes`.
6. Phone 666x374: buttons ≥ 44, one card row fully visible, no turning; touch-drag top to Coming soon, no tab tap; open/close 20× → `Product_*`, `Header_*`, `Grid_*` counts stable.
7. "Loading…" and a Buy error: status above `Header_Starter`, cells unchanged; F9: no `ShopPanel` error, no `[UiSkins] … failed`.

## Acceptance
- `lune run tools/check.luau` PASS at `<baseline>+3`; ui_scan 0.
- `git diff main -- src/shared/ShopConfig.lua src/server src/shared/Localization.lua` empty; no new remote or action.
- Backlog (a)-(d); the queue line in "Studio-Test ausstehend" (and the index queue line) for CM2-SHOPVIS steps 1-5 replaced by "CM2-SHOPSCROLL plan steps 1-7".

## Out of scope
Prices, IDs, grants, server; card visuals (SHOPVIS/SHOPART6); sticky headers; gamepad; OfferPopup.
