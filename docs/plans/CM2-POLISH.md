# CM2-POLISH — quality pass, fixes only

Pipeline `cm2-task`: planner, `implementer-high`, playtester, reviewer.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A new player on desktop and phone sees no broken layout in the Shop and HUD (Part 1). A fresh-save playthrough then finds the remaining bugs and ugly spots, which become fix items in amendments (Part 2).

## Source of truth
Backlog row 38i (CM2-POLISH: Do (1)-(4), Accept (a)-(e), phone look notes (i)-(iv)); feature freeze (PRODUCT_SPEC top, DECISION_LOG "feature freeze until the release"): fixes only; CM2-UIHALF R1 (phone action tile ≤ 44 px wide, so the tile cannot grow); CM2-KID3 limits; CM2-SHOPAPPEAL-c plan step 9 (toast waits ≤ `waitSeconds` for the storm banner).

## Implementer tier
Tier: M. Reason: layout fixes across UiTheme, UiKit, the Shop and Localization, plus Part 2 fixes; no save, money, inventory, purchase or validation change (any such fix gets its own L row).

## Skill checks
- gui: reflow, don't shrink; use the space the phone gives (the list takes the full width; no smaller text).
- gui: every tap target ≥ 44x44 px, inside the screen; check each element pair that can show together (corner X vs list, ribbon vs contents line, icon vs label).
- gui: open/close the Shop 20 times on the phone: child counts stable, no leaked connections.
- input: the corner X works by mouse, touch and gamepad (`UiKit.onActivated`, as on desktop).
- localization: player text only through `src/shared/Localization.lua` keys; English text within the KID3 limits; `de` kept in step.
- collaboration: Part 2 findings are recorded with repro before any fix.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `Dialogs.Shop.compactFooterHeight` 52 → 0; `dialogLayout` phone rule for a 0 footer |
| `src/client/UiKit.lua` | Change | `UiKit.cornerClose(button, onPhones: boolean?)` |
| `src/client/ShopPanel.client.lua` | Change | corner X on phones; Starter contents line clear of the ribbon |
| `src/shared/Localization.lua` | Change | `en.decorateTile` "Decorate" → "Decor" |
| `docs/GAME_DESIGN.md` | Change | line 96 "the Decorate tile [B]" → "the Decor tile [B]" |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 1 new test, 1 test edited |
| `tests/studio/Cases/Localization_Test.lua` | Change | 1 new test |

## Data and config
- `UiTheme.Dialogs.Shop.compactFooterHeight = 0` (was 52, PROVISIONAL 22a3b). No other config, no schema, no new keys.

## Part 1 rulings and steps
**(a) Phone Shop list 229x120 and the "X Close" footer.** Cause: `UiTheme.dialogLayout` on phones splits the inner area into a 55 % list and a ≥ 200 px right footer column; the Shop's footer only holds Close.
1. `UiTheme.dialogLayout`, compact branch: compute `local footerHeight = spec.compactFooterHeight or spec.footerHeight` first. If `hasFooter and footerHeight == 0`: `leftWidth = iw`, `list = box(0, spec.listTop, iw, ih - spec.listTop)`, `footer = box(0, ih, iw, 0)`, `rightHeader = nil` (the desktop shape); else unchanged. Only the Shop matches.
2. `UiKit.cornerClose(button: TextButton, onPhones: boolean?)`: the compact branch of `apply` runs only when `guiCompact(button) and not onPhones`; with `onPhones == true` phones use the desktop corner path (`cornerCloseBox`, glyph text, `IconCenter`, `KitCorner` art). Other callers unchanged.
3. `ShopPanel.client.lua`: `UiKit.cornerClose(closeButton, true)`. The 44x44 red X then sits on the window's top-right corner (8 px out) on every screen; the grid gets 2-3 columns from `ShopView.columns`.

**(b) Starter card on the phone.** The name failed only because the card was 229 px wide; (a) gives it about 420 px (name box about 220 px). For the contents line (y 14-28 on phones) under the "One-time offer" ribbon (y 2-22, top-right):
4. `buildHero`: `contents.Size = UDim2.new(1, -left - (if compact and badge ~= nil then 96 else 0), 0, if compact then 14 else 18)`. Desktop unchanged. No text change.

**(c) HUD "Decorate" wraps.** The phone action tile is 44x33 (UIHALF R1 caps it at 44 px wide); "Decorate" at 12 px needs about 55 px. Ruling: shorten the label, as "Decor shop"/"Decor crate" already read.
5. `Localization.Strings.en.decorateTile = "Decor"`; `de` stays "Deko". No layout change.

**(d) Snowstorm banner holds the toast.** Ruling: no change (feature freeze, not a bug). The social toast shares the banner's top-centre slot and waits up to `UiTheme.SocialToast.waitSeconds` (8) by design (SHOPAPPEAL-c step 9), then drops; the toast is social proof for others, the buyer is told by the celebration. The buyer's celebration card (`PurchaseCelebration.play`) has no storm gate in code and already shows during a storm; Part 2 step D8 confirms it. If D8 shows the card hidden or covered by the banner, that is a bug and becomes an amendment item.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `UiTheme_Test.lua` | "phone Shop list takes the full width (CM2-POLISH)" (new) | for each `PHONES` size: `d = dialogLayout(metrics(w,h), Dialogs.Shop)`: `d.list.x == 0`, `d.list.w == d.innerWidth`, `d.list.y == 92`, `d.list.y + d.list.h == d.innerHeight`, `d.footer.h == 0`, `d.rightHeader == nil`; corner `c = cornerCloseBox(d.frame.w, 12, 12)`, screen square `{d.frame.x+12+c.x, d.frame.y+12+c.y, 44, 44}` is `inside` the screen and does not `overlaps` the list in screen coords (`{d.frame.x+12, d.frame.y+12+92, d.list.w, d.list.h}`) |
| `UiTheme_Test.lua` | "desktop footers drop the Close strip" (edit) | phone part: comment "Phones drop it too (CM2-POLISH)", `phone.footer.h == 0`, `phone.list.w == phone.innerWidth` (replaces `== 52`) |
| `Localization_Test.lua` | "phone action tile labels fit (CM2-POLISH)" (new) | for `layoutTile` and `decorateTile` in `Strings.en` and `Strings.de`: `utf8.len(text) <= 6` (the 44 px phone tile holds 6 letters at 12 px; "Layout" reads whole in Studio) |

The "phone dialogs fit 70 % x 80 %" test stays green unchanged.

## Playtest (Studio, via playtester)
Smoke run plus:
1. Phone emulator 666x374, open the Shop (`press` `ShopUI` rail button): `ProductList` width ≥ 400 and ≥ 2 cards per row in the Cash section; no `Footer` button visible; `Close` 44x44 at the window's top-right, glyph only (no "Close" text), inside the screen; a tap closes. `probe "ShopUI"` 0. Repeat 667x317 and 780x281. Screenshot each.
2. Same, Starter card: `Name.TextFits` and `Contents.TextFits` true; `Contents` box does not overlap `Ribbon`. Screenshot.
3. Phone, the Decor tile: label "Decor" on one line, `TextFits` true, icon above the text without overlap. Screenshot.
4. Desktop 1920x1080: Shop corner X unchanged (44x44, 8 px out), list as before; Decor tile reads "Decor". Open/close the Shop 20 times on the phone: `Product_*`, `Header_*`, `Grid_*` counts stable.

## Part 2 — fresh-save playthrough (Studio checklist)
Run after Part 1 is green, on the merged build. Desktop 1920x1080 with real mouse clicks (Studio MCP mouse input), then one pass on the phone emulator 666x374 (taps). Fresh save: a Studio account without a save, or "New save" in the save panel, tutorial from the start. Per item: PASS, or a finding with repro, screenshot, screen and "bug" or "look". World screenshots stay BLOCKED where `screen_capture` renders black: record the numeric reading instead.
- D1 Join: plot picker (Pick), save panel (Start), spawn at the lot, hint bar within 2 s.
- D2 Tutorial to the first sale: computer, first order, truck arrival, stocking a bay, a customer buys, checkout; goal card after the tutorial.
- D3 Loop: second order with the cart, hire a worker, an HQ or lot upgrade, Welcome back card on rejoin.
- D4 Decor: decor shop buy, Decor tile opens the crate, place, turn, pick up; layout mode by tile, select and move one decor, exit.
- D5 Shop: every tab, scroll to Coming soon, Starter card, Buy opens the prompt (cancel; never complete a real Robux purchase), "Get cash" after "Not enough cash" opens the Cash tab, the HUD "+" opens Cash.
- D6 Offer pop-up (`offer` trigger or the 5 min rotation), "Not now" and X; VIP prompt if a VIP shows.
- D7 Event shop, Advent calendar claim, daily reward claim, Quests.
- D8 Storm: `stormNow {mode="warning"}`, with the banner shown, `socialToastPreview {R, DecorVillageExpress}` (display only, grants nothing): the celebration card shows and is readable (`socialtoast` → `celebrateShown` true), the toast waits; then `{mode="auto"}`.
- D9 Phone pass: D1, D2 up to the first sale, D4 and D5 again at 666x374; `probe ""` 0 on each opened window.
- D10 Work off the render/real-click residuals of "Studio-Test ausstehend" that this setup reaches (each PASS or a recorded blocker).

Findings become a ranked list in the PROGRESS entry (bug before look, then by how often a new player sees it). The planner appends the fix items as amendments to this plan (Amendment 1, 2, …, ≤ 3 KB each); a fix touching saves, money, inventory, purchases or remote validation becomes its own L row. More rounds: CM2-POLISH-2.

## Branch and merge order
REBIRTH (7) and SEASON2 (8) merge to `main` before POLISH. Code on `wip/CM2-POLISH` from `origin/main` bc7421c9; before the merge, merge the then-current `main` (with REBIRTH and SEASON2) into the branch, re-run the check, then merge after SEASON2. Expected conflicts: `UiTheme.lua` and the two test files.

## Acceptance
- `lune run tools/check.luau` green; expected 1757/1757 on bc7421c9 (1755 + 2 new); after the REBIRTH and SEASON2 merges: that `main` count + 2.
- Part 1: playtest steps 1-4 PASS with screenshots on both screens; smoke PASS.
- Part 2: row 38i Accept (a)-(c) through the checklist and the amendments.
- No new mechanics, config systems, schema change or products; Localization keys within KID3 limits.

## Out of scope
The Event shop and other phone dialogs keep their footer close (only the Shop was reported; Part 2 may file them). No change to the toast's storm wait. No tile size change (UIHALF R1). No art (CM2-UISTYLEAUDIT).

## Amendment 1 (2026-12-05): Decor tile art
Owner finding: the bottom "Decor" tile has no ChatGPT art (Layout has). Look fix, allowed under the freeze. Cause: `DecorCratePanel.lua:73` passes icon name `"decor"`; `UiTheme.ArtIcons` maps only `decorate` -> `art_tile_decorate` (uploaded, `UiAssets.lua:148`), so the tile shows the tinted `icon_decor`.

**Ruling: change the call site, do not add `ArtIcons.decor`.** `"decor"` is also used by `UiKit.headerBand` (`DecorCratePanel.lua:86`, `DecorPlaceMode.lua:596`), the crate cell fallback picture (`DecorCratePanel.lua:168`) and `AdventReveal` icon maps (lines 59, 77); a `decor` art entry would put the wreath on all of them. `"decorate"` is used nowhere else and its fallback is `IconFallback.decorate = "decor"`, so before the art loads the tile looks as today. `decorshop` (`art_icon_decor_shop`) is a separate name and stays.

Steps:
1. `src/client/DecorCratePanel.lua:73`: `UiKit.addActionTile("DecorateTile", "decorateTile", 20, "decorate", Enum.KeyCode.B)` (only the 4th argument changes). No other source change.
2. `tests/studio/Cases/UiTheme_Test.lua`, test "iconPieces": after the `layout` asserts add `art, tinted = UiTheme.iconPieces("decorate")`, `expect.equal(art, "art_tile_decorate")`, `expect.equal(tinted, "icon_decor")`, and `expect.equal(UiTheme.ArtIcons.decor, nil)` (no count change).
3. `tests/headless/run.luau`, new block right after the CM2-32/33a Layout tile block, same pcall/PASS/FAIL shape, name "client > Decor action tile shows the wreath art (CM2-POLISH A1)": read `src/client/DecorCratePanel.lua`; assert it contains `'addActionTile("DecorateTile", "decorateTile", 20, "decorate", Enum.KeyCode.B)'` and does not contain `'20, "decor", Enum.KeyCode.B'`; read `src/shared/UiTheme.lua`, assert it contains `'decorate = "art_tile_decorate"'` and `'layout = "art_tile_layout"'`.
4. `lune run tools/check.luau`: expected **1758/1758** on `wip/CM2-POLISH` (1757 + 1 new block). Commit "fix: Decor action tile shows the wreath art (CM2-POLISH A1)".

Studio (fold into the pending POLISH Studio items; real render, not only properties): desktop 1920x1080 and phone 666x374, both bottom tiles visible: `LayoutTile` and `DecorateTile` each show their illustrated art (badge image = the `art_tile_layout` / `art_tile_decorate` asset id, not the tinted glyph), labels "Layout" and "Decor" on one line, art above the text without overlap. Screenshot each screen. Header bands of the Decor crate and the placement bar still show the tinted `decor` icon (unchanged).

Acceptance: check 1758/1758 green; Studio item PASS on both screens.

## Amendment 2 (2026-12-05): RC10 fixes from Part 2
Client only; no server, save or purchase-path change; tier M.

| # | File | Change |
|---|---|---|
| F1 | `shared/MarketSeason.lua` | `current()`: `override`, else read the attribute every call; drop `cached`/`connected` |
| F2 | `client/EventShopPanel.lua` `buildRow` | Robux row, `item.ready == true`: `shopBuy`, PRIMARY, active, tap → `UiKit.requestShop("Event")`; else "Coming soon" |
| F3a | `client/UiKit.lua` | `UiKit.noteShortfall()` fires the shortfall listeners (used by `request`) |
| F3b | `SupplierTab.lua` | disabled `row.plus`/`row.max` in Buy: `l = limits(); l.cash = math.huge`; `maxAdd(cart, row.speciesId, row.sizeId, l) >= 1` → `noteShortfall()`. Disabled `recommendButton` with `recommended.reason == "InsufficientFunds"` → same |
| F3c | `DecorShopPanel.lua` | cash/cocoa cells: `short = not inFlight and cash < price` (cocoa: and not owned); `Active = enabled or short`; attribute `CashShort = short or nil` (premium nil); handler: `CashShort` → `noteShortfall()`, elseif `Active` → `buy(id)` |
| F3d | `EmployeesTab.lua` | "NoFunds" card: `Active = true` after `setButton`; `hire` starts: not busy and `StaffView.buttonState(entry, cash, false, false) == "NoFunds"` → `noteShortfall()`, return |
| F4 | `UiTheme.lua`, `Tutorial.client.lua` | `tutorialBarLayout(m, docked, low?)`: not docked, `low and m.compact` → `y = m.height - m.margin - height`; Tutorial passes `low = UiKit.isComputerOpen()` per `refresh` |
| F5 | `client/DecorBadge.lua` | `textStroke:SetAttribute("KitTextOutline", true)` |
| F6 | `shared/GameConfig.lua` | `ReturnHooks.WelcomeWaitSeconds` 20 → 120 |

Tests (+3): UiTheme_Test "phone tutorial bar below the computer tiles (CM2-POLISH A2)": each `PHONES`, n 2-4: `b = tutorialBarLayout(m, false, true).frame`, bottom = `m.height - m.margin`, no overlap with `computerMenuLayout(m, n)` tiles. `run.luau`, 2 source blocks after A1: no `cached` in MarketSeason; `UiKit.noteShortfall()` in UiKit and the 3 F3 files, `requestShop("Event")`, `"KitTextOutline", true`. Check **1829/1829**.

Studio (smoke; 1920x1080 and 666x374): S1 `marketSeason` Winter/clear ×3: AdventButton hides/shows ≤ 1 s. S2 Event shop open, `eventNow` 1796515199 → 1796515201: Advent1 → Advent2 rows; 1797119999 → 1797120001: Advent3; `adventNow` 1796515199 → 1796515201: AdventToday 5 → 6. S3 Advent1: tree "Buy" → Shop Event. S4 `setProgression {cash=50}`: locked Supplier "+", suggested order, decor Buy, Hire → GetCash → Shop Cash. S5 phone "Tap Lot Manager!": bar at the bottom, clear of tray tiles, text shown. S6 `probe` Shop/Decor/EventUI 0. S7 offer: clear OfferUI Studio attributes, `offer`, screenshots 0.5/2/5 s, read Visible, Absolute box, ancestors, DisplayOrder ≥ 14 guis; not drawn → MUST, readings to the planner. S8 rejoin a Done save: close Quests at once, and once after 40 s: Welcome ≤ 2 s after closing.

## Amendment 3 (2026-12-06): Get cash label, tray close X
Base chat, before RC10, on `wip/CM2-RC10-FINAL`. Client only; tier S (two local look fixes, no server or purchase path).

Rulings:
| # | Finding | Cause (code) | Ruling |
|---|---|---|---|
| G1 | "Get cash" reads "G●ash" | `applyGetCashArt`: `OfferArt` x 6 is inside the cash icon's UIPadding (38, text Left), so it lands at x 44-76 on the text | fix now |
| G2 | `OfferState` stays "Shown" after X / timeout | written only, never read; `runSlot` gates on `panel.Visible`; the server budget is set by `markShown` at ask time, X sends nothing | cosmetic, no revenue effect: post-ad |
| G3 | phone tray close shows no X | `trayClose` lacks `setIcon(…, "close", "left")` (all other `cornerClose` callers have it): `applyGlyphOnly` hides the text, `layoutIcon` draws nothing | fix now (one line) |

Steps:
| # | File | Change |
|---|---|---|
| G1a | `client/OfferPopup.client.lua` | top of the Get cash section: `local GET_CASH_ART_INSET = 44 -- 6 + 32 art + 6 gap` |
| G1b | same, `applyGetCashArt` art branch (after the IconHidden block) | pad = `getCashButton:FindFirstChildWhichIsA("UIPadding")`; none → new UIPadding `Name = "IconInset"`, parent the button, `getCashButton:SetAttribute("IconOwnPad", true)`. Then `pad.PaddingLeft = UDim.new(0, GET_CASH_ART_INSET)`, `pad.PaddingRight = UDim.new(0, 6)`, `getCashButton.TextXAlignment = Enum.TextXAlignment.Center` |
| G1c | same, `OfferArt` | set every call (not only on create): `image.Position = UDim2.new(0, 6 - GET_CASH_ART_INSET, 0.5, 0)` (art at x 6, text centred in x 44-134) |
| G1d | same, nil branch | after its `setIcon`: the UIPadding, if any, `PaddingRight = UDim.new(0, 0)` |
| G3 | `client/UiKit.lua` tray build | insert `UiKit.setIcon(trayClose, "close", "left")` between `UiKit.setButtonKind(trayClose, "close")` and `UiKit.cornerClose(trayClose)` |

Test: no new test, **1829/1829**. Extend the `run.luau` block "Get cash on cash-locked taps … (CM2-POLISH A2)": OfferPopup has `6 - GET_CASH_ART_INSET`; UiKit has `UiKit.setIcon(trayClose, "close", "left")`. Check green.

Studio quick check (now, real render; 1920x1080, then 666x374):
- Q1 `setProgression {cash=50}`, tap a locked Supplier "+" → GetCash shown. Screenshot; `OfferArt` right edge ≤ `KitText` text left edge, `TextFits` true. No `OfferArt` or no box on the phone: record it.
- Q2 open the computer tray: `ComputerCloseButton` shows a red X (`Icon` child or corner art), screenshot; a tap closes it.
- Q3 smoke. Readings and screenshots to PROGRESS.

Post-ad, docs step appends to row 54c CM2-POLISH-2: (15) `OfferState` stays "Shown" after X or the timeout: `hide()` sets `setState("Closed")`; (16) Welcome card "Let's go!" text contrast. "Place order" active while cash is short stays (intended).

Acceptance: G1 and G3 as above on both screens, button 140 x 44; no other file changed; check 1829/1829; Q1-Q3 PASS.
