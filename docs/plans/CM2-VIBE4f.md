# CM2-VIBE4f — Placement bars: segmented sizes, toggles, stepper, one primary action

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed/committed by: `reviewer`. Part 6 of 7 of CM2-VIBE4; needs VIBE4d. Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`. Carries the logic of the old VIBE4d in the v2 look.
Rule: everything below is decided; if something is missing, the implementer stops and reports.

## Goal
The stocking bar is a festive window (VIBE4d) with a plaque "Placing <species>" and reads left to right: an S/M/L segmented control in a sand well showing the trees per size (selected = caramel), Rotate with an R key cap, a Row toggle (sage when on) with a spacing stepper in a well that shows only while Row is on, a Return toggle, Done, and one caramel Place. Below: an info icon with the hint; "k trees waiting" sits right of the plaque. The break-area bar gets the same look.

## Source of truth
Backlog CM2-VIBE4 Accept (a), (b), (d), (e); owner chat 2026-11-28 (nine identical buttons, cryptic Row/Gap/Store, primary not marked); `assets/ui/src/ui_v2_spec.md` "Placement bar". Phone frame boxes stay (CM2-UI3 baseline); the desktop bar moves 12 px up (≥ 24 px from the screen bottom).

## Implementer tier
Tier: M. Reason: layout math change with tests, a stateful segmented control, conditional stepper and toggles in a mode script.

## Skill checks
- gui: every control ≥ 44×44 at every MATRIX size; no control overlaps another, the header or the reason line.
- gui: hidden controls leave their cells empty (positions never jump); `probe` 0.
- gui: states not colour alone: selected segment = Primary skin + `setSelected`; toggles on = fill + accent icon + text.
- input: tap/click paths unchanged; the bar still blocks world clicks (BreakAreaMode MouseEnter logic untouched); key cap from `UserInputService:GetStringForKeyCode`, shown only for `PreferredInput.KeyboardAndMouse` (observed, not cached).
- localization: keys below in en and de; species names as today.

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | `stockingBarLayout` cells, desktop lift |
| src/shared/Localization.lua | Change | keys |
| src/client/StockingMode.client.lua | Change | segments, wells, toggles, stepper, key cap, labels |
| src/client/BreakAreaMode.lua | Change | `controls.SizeSmall`, icons, plaque |
| tests/studio/Cases/UiTheme_Test.lua, Localization_Test.lua | Change | |

## Data and config
`stockingBarLayout` (header and reason boxes unchanged; `Place` spans two cells; `row()` as today):
- Single row (not compact, `unit >= MinTouch`): `{ "SizeSmall", "SizeMedium", "SizeLarge", "Rotate", "Row", "GapDown", "Gap", "GapUp", "Store", "Done", "Place" }`, `unit = floor((w − 2·8 − 11·6) / 12)`, y 58; frame y `m.height − m.margin − 110 − 12`.
- Two rows: top `{ "SizeSmall", "SizeMedium", "SizeLarge", "Rotate", "Store", "Done" }`, bottom `{ "Row", "GapDown", "Gap", "GapUp", "Place" }`, `unit = floor((w − 2·8 − 5·6) / 6)`, y as today; frame y as today on compact, `− 12` when not compact.
- Checked widths: 666 phone → unit 47; 720×520 → 56; 960×542 single row → 45; 1920 → 56.

| Key | en | de |
|---|---|---|
| stockingSizeSegment (new) | `%s · %d` | `%s · %d` |
| sizeShortSmall / Medium / Large (new) | S / M / L | K / M / G |
| stockingPlacing (new) | Placing %s | Platziere %s |
| stockingWaiting (new) | %d trees waiting | %d Bäume warten |
| stockingRowOn, stockingRowOff | Row | Reihe |
| stockingStoreOn, stockingStoreOff | Return | Zurück |
| stockingStoreAction | Return tree | Baum zurück |
| stockingGap | Spacing %s | Abstand %s |
| stockingRowHint (new) | Places up to %d trees in a row. Use − and + to change the spacing. | Setzt bis zu %d Bäume in einer Reihe. Mit − und + änderst du den Abstand. |

## Steps
1. UiTheme: replace the three row lists, both `unit` formulas and the single-row width check as above; desktop frame y −12. Update any test assert on the desktop frame y by −12; phone values unchanged.
2. StockingMode `buildBar`:
   - Drop `Size` and `Gap` actions; add `SizeSmall`/`SizeMedium`/`SizeLarge` → `chooseSize(current, id)`.
   - Fills: Place Primary, others Sand. `Gap` becomes `UiKit.label(frame, "Gap", "", UiTheme.TextSize.Small)` in Session field `gapLabel: TextLabel`: centred, wrapped, `TextScaled` with UITextSizeConstraint (Max Small, Min 10), placed from `controls.Gap`.
   - Wells: Frames `SizeWell` (union of the three size boxes) and `GapWell` (GapDown..GapUp), each grown by 2 px, `setCardKind(well, "well")` (fallback fill ListWell, radius Button), ZIndex 0, Active/Interactable false; placed in `onLayout`. `GapWell.Visible` follows `rowOn`.
   - Icons: `setIcon(button, icon, "top")`: Rotate rotate, Row row, Store returnbay, GapDown minus, GapUp plus, Done close; Place `setIcon(place, "place", "left")`. Segments no icon.
   - `KeyCap` TextLabel on Rotate: text `UserInputService:GetStringForKeyCode(Enum.KeyCode.R)`, `AutoLocalize = false`, 18×18 at (w − 22, 4), font Title, TextSize Small, `setCardKind(keyCap, "well")`; visible only while `PreferredInput == KeyboardAndMouse`.
   - Header: `UiKit.headerBand(header, "tree", "left")` (VIBE4d amendment: plaque across the top edge on desktop). Reason: in `onLayout`, non-compact → `setIcon(reason, "info", "left")`; compact → destroy its `Icon` child and set the PaddingLeft that `setIcon` wrote back to 0 (the two-line phone reason keeps its full width).
   - `Waiting` label (Small, GoldText, right-aligned, wrapped off) on non-compact screens in the header row: x `header.x + header.w − 160`, width 160, y/h of header; the header label is placed 168 px narrower there (the plaque hugs its text inside it); hidden on compact. The reason box is unchanged.
3. `chooseSize(current, id)`: if `count(current.bay, id) > 0` then `current.sizeId = id`; `render(current)`. Delete `cycleSize`.
4. `render`:
   - Header `localizedFormat("stockingPlacing", speciesName(current.speciesId))`; the `stockingHeader*` keys stay defined.
   - Segment: Text `localizedFormat("stockingSizeSegment", localized("sizeShort" .. id), count(bay, id))`; `selected = id == current.sizeId`; `UiKit.setEnabled(button, count > 0, if selected then Colors.Primary else Colors.Sand)`; `setSelected(button, selected)`.
   - Row: Text `stockingRowOn`/`Off`; `setFill(Row, if rowOn then Valid else Sand)`; `setSelected`, `setIconAccent(Row, rowOn)`.
   - `GapDown`, `gapLabel`, `GapUp`, `GapWell`: `Visible = rowOn`; label `stockingGap` with `%.1f` as today.
   - Store: same pattern with `storeOn` and fill Selected when on. Place/Done logic unchanged; Place text `stockingStoreAction` when storeOn.
   - Waiting: `localizedFormat("stockingWaiting", count(Small) + count(Medium) + count(Large))`.
5. `hint(current)`: not `storeOn` and `rowOn` → `localizedFormat("stockingRowHint", math.min(count(current.bay, current.sizeId), PLACEMENT.RowMax))`; other branches unchanged.
6. BreakAreaMode: `layout.controls.Size` → `layout.controls.SizeSmall`; `setIcon(…, "left")` Rotate rotate, Place place, Cancel close; Place Primary, Cancel Sand; `UiKit.headerBand(header, "employees", "left")`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | keeps the stocking bar inside the safe area | `ids` = the 11 single-row ids; other asserts unchanged |
| UiTheme_Test | groups the stocking controls (new) | every MATRIX size: SizeSmall.x < SizeMedium.x < SizeLarge.x on one y; GapDown, Gap, GapUp on one y in order; Place.w == 2·SizeSmall.w + gap; every other control SizeSmall.w; all ≥ 44 high and wide |
| UiTheme_Test | desktop bar clears the bottom (new) | non-compact MATRIX: `frame.y + frame.h <= m.height − 24` |
| UiTheme_Test | phone boxes stay within the CM2-UI3 baseline | unchanged, PASS |
| Localization_Test | stocking keys (new) | every key above in en and de; `format("en","stockingSizeSegment","S",3) == "S · 3"` |

## Playtest (Studio; queued for CM2-RC5)
1. Stocking at a bay with trees (prompt `StockBay`): `StockingUI/StockingBar/SizeSmall|SizeMedium|SizeLarge` exist; the selected one has `KitSelected`; a size with 0 trees has `KitDisabled`; Header text starts "Placing ".
2. Press `Row` → `GapDown`, `Gap`, `GapUp`, `GapWell` visible, Reason shows the row hint; again → hidden.
3. Press `Store` → Place text "Return tree"; `Done` → bar gone.
4. `probe "StockingUI"` → 0; break-area bar (Lot Manager → Employees → Move break area) `probe "BreakAreaUI"` → 0.
5. Phone 667×317 readings → CM2-UIP.

## Acceptance
- Standard checks; headless = previous + 3; `ui_scan` 0; `rojo build`.
- Tutorial targets `Place`/`Done` keep their names; no server, remote or `Stocking` rule change.

## Out of scope
New placement behaviour (row length, spacing range, Return rules stay).
