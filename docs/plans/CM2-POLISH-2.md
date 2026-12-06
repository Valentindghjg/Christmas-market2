# CM2-POLISH-2 — second polish round (post-ad fixes)

Pipeline `cm2-task`. Everything below is decided; if something is missing the implementer stops and reports.

## Goal
Post-ad findings fixed: Shop keeps its tab after a cancelled prompt, phone Decor/Event use the full width, texts fit and suit every input.

## Source of truth
Row 54c items (1)-(20); CM2-POLISH A2 F3c, A3; CM2-RC10-FIX4 `getCashBox`; feature freeze; roll forward from RC10 `21e4582c`.

## Implementer tier
Tier: M. Reason: client UI fixes across many modules plus UiTheme layout logic; no server, save, money or purchase change.

## Skill checks
- gui: reflow, don't shrink: phone lists take the full width; no text size goes down.
- gui: check pairs shown together: corner X vs list, Get cash vs status, community title vs garland.
- gui: open/close Decor shop, crate and Event 20× on the phone: child counts stable, no leaked connections.
- input: lot picker hint from `PreferredInput` + its changed signal, never `TouchEnabled`; shared hints say "Press".
- localization: text only via `Localization.lua` keys, en and de in step, KID3 limits.
- luau-core: `hide()` must not overwrite "Prompted"; `if` expressions, no `or` fallbacks.
- collaboration: (1) is fixed cause-independently (restore on prompt finish).

## Triage (bug before look, by how often a new player sees it)
Bugs: 1. (1) → A1; 2. (7) → A2; 3. (6) → A3. Looks: 4. (2)+(11) (the Event title sits in the 200 px phone column) → B1; 5. (4) → B2; 6. (5) → B3; 7. (8) → B4; 8. (9) → B5; 9. (17) → B6; 10. (20) → B7. Cosmetic: 11. (16), (18), (10) → A4.
Out: (3) needs a phone card redesign → new row 54d CM2-SHOPPHONECARD (M, `later`); (12) by design (CM2-UVF10: the stocking bar's `stockingHintTouch` is the hint); (13) S8 PASS 99268efc; (14) fixed by A3, rest → (16)/(17), "Place order" intended; (15) watch; (19) fixed by FIX4; Advent board is not 1-column (reading only). No item touches saves, money, inventory, purchases or validation: no L row.

## Part A (commit "fix: shop tab after a cancelled prompt, hints, plurals (CM2-POLISH-2 A)")
A1. `ShopPanel.client.lua`: local `promptTab: string? = nil`; in `buy` on `response.ok`: `promptTab = active`. New `promptDone()`: if `status.Text == localized("shopPromptOpen")` → `status.Text = ""`, `setStatusError(status, false)`; if `panel.Visible and promptTab ~= nil and active ~= promptTab` → `jumpTo(promptTab, true)`; `promptTab = nil`. Connect `MarketplaceService.PromptProductPurchaseFinished` (first arg `userId == player.UserId`) and `PromptGamePassPurchaseFinished` (first arg `== player`) to it. `close()`: `promptTab = nil`. `DecorShopPanel.lua`: same two connections clear `status` when it shows `shopPromptOpen`.
A2. `Localization.lua`, the 10 keys tutorialComputerPrompt, tutorialOrder, tutorialStockPrompt, tutorialCheckout, tutorialSkipConfirm, teamRemoveConfirm, teamLeaveConfirm, saveErrorElsewhere, saveErrorNotElsewhere, tutorialPlace: en word "Tap" → "Press" (e.g. "Press Lot Manager!", "Press again"); de "Tippe auf"/"Tippe" → "Drücke", "tippen" → "drücken"; tutorialPlace en "Pick a spot to place!", de "Wähle einen Platz!". Touch-only keys stay. `PlotPicker.lua` `layout()`: `ui.hint.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse`; one module-level `UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)`.
A3. New keys en/de: `miniAdventSubOne` "1 door to open"/"1 Türchen offen"; `returnAdventOne` "1 Advent door to open"/"1 Adventstürchen offen"; `stockingWaitingOne` "1 tree waiting"/"1 Baum wartet". `LocalizationWinter.en`: `stockingWaitingOne = "1 item waiting"` (after `stockingWaiting`). Call sites pick the `One` key when the count is 1: `UiController.client.lua:538`, `StockingMode.client.lua:448`, `ReturnHooks.adventLine` (args unchanged); add `"returnAdventOne"` to `ReturnHooks.KEYS`.
A4. `OfferPopup.client.lua` `hide()`: after `panel.Visible = false`: `if gui:GetAttribute("OfferState") == "Shown" then setState("Closed") end`. `applyGetCashArt` nil branch, IconHidden block, after the padding reset: `getCashButton.TextXAlignment = Enum.TextXAlignment.Left`. `DecorCratePanel.lua:298-300`: delete the Studio print. `DecorPlaceMode.lua` `trace`: print only when `RunService:IsStudio() and workspace:GetAttribute("DecorTrace") == true`.

## Part B (commit "fix: phone decor and event lists full width, texts fit (CM2-POLISH-2 B)")
B1. (Amendment 1) `UiTheme.lua`: `DialogSpec.compactFooterBelow: boolean?`; `dialogLayout` compact branch, first: if `hasFooter and spec.compactFooterBelow` → `fh = spec.compactFooterHeight or spec.footerHeight`; `leftWidth = iw`; `list = box(0, spec.listTop, iw, ih - spec.listTop - fh - GAP)`; `footer = box(0, ih - fh, iw, fh)`; `rightHeader = nil`. `Dialogs.Decor` and `Dialogs.Event`: `compactFooterBelow = true`, `compactFooterHeight = 28`; `Dialogs.Event.minList` 100 → 64. `decorShopCell`/`DecorShopGrid` stay as LIVEFIX1 left them (no change). Decor shop, crate, Event panels: `UiKit.cornerClose(closeButton, true)`; status/`placedLabel` `UDim2.fromScale(1, 1)` on all screens (except B7). B8 adds the radio.
B2. `SavePanel.lua`: `Session.scrollToEnd: boolean?`, set on a newSave `response.ok` before `SavePanel.refresh()`; end of render: if set → clear, `task.defer`, one `RunService.Heartbeat`, then `ui.cards.CanvasPosition = Vector2.new(0, math.max(0, AbsoluteCanvasSize.Y - AbsoluteWindowSize.Y))`. `cardSizes` compact: `renameWidth = 96` (const `COMPACT_RENAME_WIDTH`); Rename `TextWrapped = false`.
B3. `shopValueTree` en "≈ $%s · %d firs", de "≈ $%s · %d Tannen" (same args); comment `Playtest/Steps/ShopValue.lua:18` to match.
B4. New key `adventKidDecorNamed` en "New: %s!", de "Neu: %s!". `AdventReveal.lua` `kidWordText`: `view.kind == "decor" and view.decorId ~= nil` → `localizedFormat("adventKidDecorNamed", localized(DecorShop.nameKey(view.decorId)))` (require `DecorShop`). At lines 564-568: decor-named → `p.amount.TextScaled = true` + `UITextSizeConstraint` "WordFit" (Max = word size, Min 14); other kinds `TextScaled = false`, no "WordFit".
B5. `communityPopupLayout`: `g = festiveGarlandBox(w, m.compact)`; `top = math.max(0, math.ceil(g.y + g.h) - spec.pad + 2)`; frame `h + top`; title `y = top`; body/picture `y = 26 + top`; buttons and close keep their offsets from `ch`/0.
B6. `ReturnPanel.lua`: `local PRIMARY = UiKit.Colors.Primary`; `goButton = footerButton("Go", PRIMARY)`, then `goButton.TextColor3 = CREAM`.
B7. `getCashBox(m, "Decor")`: compact → nil; desktop `d = dialogLayout(m, Dialogs.Decor)`, box `(d.frame.x + 12 + d.innerWidth - 140, d.frame.y + 12 + d.innerHeight - 48, 140, 44)`, nil if not `inside`. `DecorShopPanel` desktop status width `UDim2.new(1, -148, 1, 0)`. `OfferPopup` `placeGetCash`: `gui.DisplayOrder = if getCashBox ~= nil and UiKit.heldModal() == "Decor" then 16 else 14` (DecorUI is 15).
B8. (Amendment 1, item (21)) `Dialogs.Radio`: `compactFooterBelow = true`, `compactFooterHeight` 52 → 44 (title back on top, full width, via `bindDialog` restore; status + Close in the footer below the tiles). `radioTiles`: `cols = count` on all screens (one row of 5; phone tiles 82×120 at 666x295); comment "3 + 2" → "one row". No `Radio.client.lua` change.

## Tests (headless) — expected **N+6, all PASS** (N = count on `main` 2130dac6; Amendment 1)
| File | Test | Asserts |
|---|---|---|
| UiTheme_Test | "phone Decor and Event lists full width (CM2-POLISH-2)" | PHONES × both specs: list x 0, w `innerWidth`; footer `(0, ih-28, iw, 28)`; `list.y+list.h+8 == footer.y`; `rightHeader` nil; corner square as in the Shop test: inside, clear of the list |
| UiTheme_Test | edit "decor shop grid" LIVEFIX1 test (line ~3843) | add: 666x295 Decor list (`inner = list.w - pad.left - pad.right`): `decorShopCell(inner, true)` cols 3, cellW ≥ `compactCell`, `3*cellW + 2*gap` in `[inner-3, inner]`; `decorShopCell(436,true)` 3,138,228; `(100,true)` 1,100,190; `(1000,false)` 3,326,416 |
| UiTheme_Test | edit "radio tiles fill the window (CM2-LIVEFIX1)" | compact: `cols` 5 (was 3), rest kept (fill, cellH ≥ 44, icon ≥ 32); 666x295: footer `(0, ih-44, iw, 44)`, `rightHeader` nil, `list.w == innerWidth` |
| UiTheme_Test | "community popup title clears the garland (CM2-POLISH-2)" | 1564x730, 844x390: `title.y + pad >= g.y + g.h`, title clear of body |
| UiTheme_Test | edit getCashBox test (line ~2664) | "Decor": nil when compact; else the B7 box, inside the screen |
| Localization_Test | "singular count keys (CM2-POLISH-2)" | 3 `One` keys en/de, no `%`; `adventKidDecorNamed` one `%s` |
| Localization_Test | "shared hints are input-neutral (CM2-POLISH-2)" | the 10 A2 keys in en: no word "Tap"; edit line 488 to "Press Stock!" |
| ReturnHooks_Test | "one Advent door uses the singular key (CM2-POLISH-2)" | claimable 1 → `returnAdventOne`, 3 → `returnAdvent`; line 165 → `returnAdventOne` |
| `run.luau` | block "client > POLISH-2 sources" | strings: both `Prompt…PurchaseFinished` (ShopPanel), `PromptProductPurchaseFinished` (DecorShopPanel), `setState("Closed")`, `PreferredInput` (PlotPicker), `footerButton("Go", PRIMARY)`; absent: `print("[DECOR] celebrate` |
Old-shape/old-text asserts get the new values, nothing else.

## Playtest (Studio, queued; desktop 1920x1080 and phone 666x374)
Smoke, then (screenshots, `probe` 0 per window):
1. Shop: Passes, Buy, cancel → `Category` "Passes", status "" ≤ 2 s; same on Cash; premium decor Buy cancel → decor status "".
2. Phone Decor shop, crate, Event: list w ≥ 400, decor columns ≥ 2, names and "+X% customers" `TextFits`; corner X 44×44 inside, tap closes; status after a refused buy. `marketSeason Winter` + `eventNow` in the New Year window: title `TextFits` both screens, then auto. Advent: read list w, columns.
3. New save → its card in view; phone Rename `TextFits`. Special tree value line `TextFits`. Plurals with 1 door, 1 tree.
4. Desktop tutorial "Press …"; lot picker hint on desktop, hidden on phone. Advent decor door "New: <name>!" fits; community title clear of the garland; "Let's go!" readable.
5. Offer X → `OfferState` "Closed", Buy → "Prompted"; no `[DECOR]` console lines.
6. Desktop decor shop, `setProgression {cash=50}`, locked Buy → Get cash at the footer right, on top, clear of the status; click → Shop Cash. Phone: none. Phone tutorial stocking: stocking bar hint visible.

## Acceptance
- `lune run tools/check.luau` green, N+6 all PASS (see Tests); branch `wip/CM2-POLISH-2` from `main`, merged after Studio PASS.
- Playtest 1-6 PASS on both screens; smoke PASS.
- No schema, save, server, product or mechanic change; KID3 kept.

## Out of scope
As triaged above; Advent board layout; art (CM2-UISTYLEAUDIT).

## Amendment 1 (2026-12-06, after LIVEFIX1 7c96ea9f)
- Superseded: the old B1 `decorShopCell` formula (cell + 64, desktop fixed `cell`) and its test values; LIVEFIX1's owner-requested grid (cells share the width, cellH = cellW + 90) stays. Decor shop and crate already call it: no change there.
- A3: Winter override added (Winter text must not say "tree"); fixes LocalizationWinter_Test.
- B8 new: (21) compact radio right column half empty. Footer-below alone fails the LIVEFIX1 phone icon floor (3+2 rows in 120 px → icon 24 < 32), so the tiles go to one row of 5 (icon 66). Playtest 2 adds: phone radio, five tiles in one row, labels en/de `TextFits`, title on top, Close 44 px tap closes.
- (22) Welcome-back over the open radio: out → follow-up row (planner files it, `later`, S/M, investigate). Not a layout fix: both claim `UiKit.claimModal`, which already closes the other holder, and `tryWelcome` waits for `ReturnPanel.screenFree()`; the overlap's cause is unknown (repro needed: order, path that opened the radio, whether `MiniDaily`/session card is the "card").
- Pending items stay as planned: "singular count keys" and the run.luau "client > POLISH-2 sources" block go green with B4/B6.

## Amendment 2 (2026-12-06, B8 vs the 22a3b phone fit test)
- Decision (a): `Dialogs.Radio.minList` 120 → 100, comment `-- CM2-POLISH-2: one row of five tiles; list 108 px at 780x281 (tiles 98x108, icon 64)`. Same value and reason as Shop/Event minList 100 (22a3b). (b) rejected: Close must stay 44 px (MinTouch). (c) rejected: `listTop` 40 is the title row restored by B8.
- Test expectation: the existing UiTheme_Test "phone dialogs fit 70 % x 80 % of the safe area (22a3b)" passes unchanged (Radio list 108 ≥ 100 at 780x281); no test edits, no new test. Suite count stays N+6, all PASS (1847/1847). The LIVEFIX1 phone icon floor (≥ 32) still holds (icon 64).
