# CM2-VIBE4g — Window contents: Lot Manager tabs, Supplier rows and cart, selected states, tutorial bar

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed/committed by: `reviewer`. Part 7 of 7 of CM2-VIBE4; needs VIBE4d (can run before or after e and f). Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`. Last part: its playtest is the CM2-VIBE4 milestone playtest (queued for CM2-RC5).
Rule: everything below is decided; if something is missing, the implementer stops and reports.

## Goal
Inside the windows the v2 look is complete: chunky Lot Manager tabs with icon badges (selected caramel), Supplier rows with a pine tree badge, a coloured demand chip and the −/qty/+ stepper in a sand well, a warm sand cart card, consistent selected states (active card skin) in Shop, Supplier, Pricing, Saves, Team and Find players, caramel claimable days and doors, and a festive tutorial hint bar.

## Source of truth
`assets/ui/src/ui_v2_spec.md` "Lot Manager tabs", "List rows", "Cart footer"; v2 Figma frame "v2 Lot Manager — Supplier"; owner chat 2026-11-28 ("clear empty, disabled and selected states"). Deviation: Supplier rows keep their 44 px pitch and stay transparent (a card with lip needs a row-pitch change: follow-up), and locked rows do not exist in today's Supplier tab, so no fade rule. Every other list row already is a `UiKit.card` and got the card skin in VIBE4c.

## Implementer tier
Tier: M. Reason: one layout function gains conditional boxes with tests, plus call-site changes in 9 files.

## Skill checks
- gui: no box overlaps another in a Supplier row at any MATRIX size; text keeps ≥ 140 px or the chip/badge drop out (rule below); `probe` 0.
- gui: selected = `setSelected` (active skin + 2 px outline value) plus fill, never colour alone; the demand chip has a word.
- gui: tap targets unchanged (≥ 44 px); decorations Active/Interactable false.
- localization: keys below in en and de.
- luau: no literal colours or sizes (`ui_scan` 0).

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | `SupplierRowLayout.badge`, `.chip` |
| src/shared/Localization.lua | Change | demand keys |
| src/client/LotManager.lua | Change | tab fills, cash pill |
| src/client/LotManagerTabs/{SupplierTab, PricingTab}.lua | Change | row decor, cart card, selected |
| src/client/{ShopPanel.client, SavePicker.client, TeamPanel.client, TeammateFinder.client, QuestPanel, Tutorial.client}.lua | Change | selected states, tutorial bar |
| tests/studio/Cases/UiTheme_Test.lua, Localization_Test.lua | Change | |

## Data and config
- `SupplierRowLayout` gains `badge: Box?`, `chip: Box?`. With `W`, `o` as today, not compact:
  - `badge = box(0, 4, 36, 36)`, `text.x = 44`, `text.w = W − 208 − o − 44`;
  - buy view: `chip = box(W − 208 − 108, 11, 100, 22)` and `text.w −= 112`;
  - if `text.w < 140`: drop the chip (`text.w += 112`); if still `< 140`: drop the badge (`text.x = 0`, `text.w += 44`).
  - Compact: as today, `badge = nil`, `chip = nil`.
- Localization en / de: `demandHigh` "High demand" / "Hohe Nachfrage"; `demandNormal` "Normal" / "Normal"; `demandLow` "Low demand" / "Wenig Nachfrage".
- Demand chip colours: High Valid, Low Brick, else Muted.

## Steps
1. UiTheme `supplierRowLayout`: the rules above.
2. LotManager:
   - `updateTabs`: `UiKit.setFill(tab, if selected then Colors.Primary else Colors.Sand)` (was Selected), then `setSelected`, `setIconAccent` (VIBE4d).
   - Compact `ManagerCash`: `setCardKind(cashLabel, "tint", "Primary")` (Cream text with `TextOutline`).
3. SupplierTab rows (built once, placed in the existing loop):
   - Per row `Badge` = `UiKit.iconBadge(frame, "tree", 36, "PineTint", "Pine")`; placed from `rowLayout.badge`, hidden when nil.
   - Per row `DemandChip` TextLabel (Small, Title font, centred, `TextScaled` with UITextSizeConstraint Max Small Min 10): `setCardKind(chip, "tint", colour)` with the demand colour; text `demandHigh/Normal/Low` from the same `demand[row.key]` value `infoKey` uses; placed from `rowLayout.chip`, hidden when nil or in the sell view.
   - Per row `StepWell` Frame (union of `minus`, `qty`, `plus` boxes grown 2 px), `setCardKind(well, "well")`, ZIndex 0, Active/Interactable false.
   - `modeBuy`/`modeSell`: replace the two `BackgroundColor3` lines with `UiKit.setFill(…, if active then Colors.Selected else Colors.Sand)`; `setSelected` stays.
4. SupplierTab cart: Frame `CartCard` behind `CartInfo`, `CartLines`, `ClearCart`, `OrderTrees` (union of their placed boxes grown 6 px, recomputed where they are placed), `setCardKind(cartCard, "cardSand")` (fallback fill Sand), ZIndex 0, Active/Interactable false; `CartInfo` font Title.
5. PricingTab `autoButton`: `UiKit.setFill(autoButton, if automatic then Colors.Selected else Colors.Sand)` and `setSelected(autoButton, automatic)`.
6. Selected states: ShopPanel category buttons, SavePicker, TeamPanel and TeammateFinder size buttons: wherever the code sets the `SELECTED` fill, also call `UiKit.setSelected(button, isSelected)` (and `false` for the others).
7. QuestPanel daily strip: the claimable day (`index == nextDay and claimable`) uses `Colors.Primary` instead of `SELECTED`; claimed days Sand, future days Row (as today).
8. Tutorial bar: `UiKit.festive(bar, { garland = false })`; `setIcon(hintText, "info", "left")` when `layout.showText`; SkipTutorial stays Sand. The arrow and highlight are unchanged.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | supplier row boxes (new) | every MATRIX size and both views: badge, chip, text, minus, qty, plus, max, sell pairwise non-overlapping; `text.w >= 140` whenever badge or chip is present; compact → no badge, no chip |
| UiTheme_Test | supplier row decor at 1920 (new) | 1920×1022 buy view: badge and chip present, `text.x == 44` |
| UiTheme_Test | existing supplier row tests (lines ~791, ~1038, ~1085, ~1144) | update only the `text` x/w expectations to the new rule; PASS |
| Localization_Test | demand keys (new) | three keys in en and de |

## Playtest (Studio; CM2-VIBE4 milestone, queued for CM2-RC5)
1. Full smoke run plus: open every window from the rail and the stocking and break-area bars; `probe ""` → 0 problems each; hook `skins` → no failed names.
2. Lot Manager → Supplier: `Row_<species>_<size>` has `Badge`, `DemandChip` (text one of the three keys), `StepWell`; `CartCard` exists; press `Tab_Pricing` → its fill Primary, `KitSelected` true.
3. Shop: press a category → it has `KitSelected`, the previous one not.
4. Tutorial (fresh save, `resetTutorial`): `TutorialUI` bar has `SnowCap`; arrow targets unchanged.
5. HUD hide (U) and snow unchanged; phone readings 667×317 and 666×374 → CM2-UIP; the `UiTheme_Test` phone baselines PASS.

## Acceptance
- Standard checks; headless = previous + 3; `ui_scan` 0; `rojo build`.
- After this part CM2-VIBE4 Accept (a)–(f) are met headlessly; Studio parts wait for CM2-RC5, phone parts for CM2-UIP.
- No server, remote, save or rule change.

## Out of scope
Supplier row cards with lip (row pitch change), new window layouts, merged windows, tutorial copy.
