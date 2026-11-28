# CM2-VIBE4d — Placement bars: grouped controls, one primary action

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed and committed by: `reviewer`. Part 4 of 5 of CM2-VIBE4; depends on CM2-VIBE4b (icons). Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The stocking bar reads left to right as a person thinks:
- which size (a S/M/L segmented control showing how many trees of each size the bay holds);
- how (Rotate, Row, and a spacing stepper that only shows while Row is on);
- a Return mode;
- one caramel Place button, then Done.

The break-area bar gets icons and the same primary/secondary split.

## Source of truth
Backlog CM2-VIBE4 Accept (a), (b), (d), (e); owner chat 2026-11-28 (9 identical buttons, cryptic Row/Gap/Store, primary not marked). The frame boxes and phone baselines stay (`stocking` 333×154 etc.); only the controls inside the frame are redistributed.

## Implementer tier
Tier: M. Reason: layout math change with tests, a stateful segmented control and conditional stepper in a mode script.

## Skill checks
- gui: every control ≥ 44×44 at every MATRIX size; no control overlaps another, the header or the reason line.
- gui: hidden controls (`Visible = false`) leave their cells empty, so positions never jump; `probe` 0.
- gui: states are not colour alone (selected segment and active toggles get the 2 px Header outline and a caramel icon).
- input: tap and click paths unchanged; the bar still blocks world clicks under it (existing MouseEnter logic in BreakAreaMode untouched).
- localization: new keys in en and de; species names stay as today.

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | `stockingBarLayout` cells |
| src/shared/Localization.lua | Change | keys below |
| src/client/StockingMode.client.lua | Change | segments, toggles, stepper, labels |
| src/client/BreakAreaMode.lua | Change | `controls.SizeSmall`, icons |
| tests/studio/Cases/UiTheme_Test.lua, Localization_Test.lua | Change | |

## Data and config
`stockingBarLayout` (frame, header and reason boxes unchanged; `Place` spans two cells):
- Single row (not compact, when `unit >= MinTouch`): `{ "SizeSmall", "SizeMedium", "SizeLarge", "Rotate", "Row", "GapDown", "Gap", "GapUp", "Store", "Place", "Done" }`, 12 cells, `unit = floor((w - 2*STOCKING_PADDING - 11*STOCKING_GAP) / 12)`, y 58.
- Two rows: top `{ "SizeSmall", "SizeMedium", "SizeLarge", "Rotate", "Store", "Done" }`, bottom `{ "Row", "GapDown", "Gap", "GapUp", "Place" }`, 6 cells each, `unit = floor((w - 2*STOCKING_PADDING - 5*STOCKING_GAP) / 6)`, y as today (58/106 compact, 52/102 regular).
- `row()` places Place as `2*unit + STOCKING_GAP` (as today). Checked widths: 666 px phone → unit 47; 720×520 → 56; 960×542 single row → 45; 1920 → 56.

Localization (en / de):

| Key | en | de |
|---|---|---|
| stockingSizeSegment (new) | `%s · %d` | `%s · %d` |
| sizeShortSmall / Medium / Large (new) | S / M / L | K / M / G |
| stockingRowOn, stockingRowOff | Row | Reihe |
| stockingStoreOn, stockingStoreOff | Return | Zurück |
| stockingStoreAction | Return tree | Baum zurück |
| stockingGap | Spacing %s | Abstand %s |
| stockingRowHint (new) | Places up to %d trees in a row. Use − and + to change the spacing. | Setzt bis zu %d Bäume in einer Reihe. Mit − und + änderst du den Abstand. |

## Steps
1. UiTheme: replace `STOCKING_SINGLE_ROW`, `STOCKING_TOP_ROW`, `STOCKING_BOTTOM_ROW` and the two `unit` formulas as above; adjust the single-row width check to the new 12-cell formula. Nothing else in the function changes.
2. StockingMode build (`buildBar`):
   - Drop `Size` and `Gap` from `actions`; add `SizeSmall`/`SizeMedium`/`SizeLarge`, each calling `chooseSize(current, id)`.
   - Buttons as today: Primary for Place, Sand otherwise.
   - `Gap` becomes `UiKit.label(frame, "Gap", "", UiTheme.TextSize.Small)`, kept in a new Session field `gapLabel: TextLabel`: centred, `TextWrapped`, `TextScaled` with a UITextSizeConstraint (Max Small, Min 10), placed from `layout.controls.Gap`.
   - Icons via `UiKit.setIcon(button, icon, "top")`: Rotate rotate, Row row, Store putBack, GapDown minus, GapUp plus, Done close. Place uses `setIcon(button, "place", "left")`. Segments get no icon.
3. `chooseSize(current, id)`: if `count(current.bay, id) > 0` then `current.sizeId = id`; then `render(current)`. Delete `cycleSize` (no other caller).
4. `render`:
   - The header shows only `speciesName(current.speciesId)`; the `stockingHeader*` keys stay defined.
   - Each segment: Text `localizedFormat("stockingSizeSegment", localized("sizeShort" .. id), count(bay, id))`; `selected = id == current.sizeId`; `UiKit.setEnabled(button, count(bay, id) > 0, if selected then Colors.Selected else Colors.Sand)`; `UiKit.setSelected(button, selected)`.
   - Row: Text `stockingRowOn`/`Off`; fill Selected when on, else Sand (`UiKit.setFill`); `setSelected(Row, rowOn)`; `setIconAccent(Row, rowOn)`.
   - `GapDown`, `gapLabel`, `GapUp`: `Visible = current.rowOn`; the label text is `stockingGap` with `%.1f` as today.
   - Store: the same pattern with `storeOn`. Place and Done keep their logic, with Place text `stockingStoreAction` when storeOn.
5. `hint(current)`: when not `storeOn` and `rowOn`, return `localizedFormat("stockingRowHint", math.min(count(current.bay, current.sizeId), PLACEMENT.RowMax))`; the other branches stay.
6. BreakAreaMode: `layout.controls.Size` → `layout.controls.SizeSmall` (same y and h).
   - Icons with `setIcon(button, icon, "left")`: Rotate rotate, Place place, Cancel close.
   - Place stays Primary and Cancel stays Sand.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | keeps the stocking bar inside the safe area | `ids` = the 11 ids of the single row; all other asserts unchanged |
| UiTheme_Test | groups the stocking controls (new) | at every MATRIX size: SizeSmall.x < SizeMedium.x < SizeLarge.x on one y; GapDown, Gap, GapUp on one y, in that order; Place.w == 2·SizeSmall.w + (SizeMedium.x − SizeSmall.x − SizeSmall.w); every other control has SizeSmall.w |
| UiTheme_Test | phone boxes stay within the CM2-UI3 baseline | unchanged, PASS |
| Localization_Test | stocking keys (new) | every key in the table exists in en and de; `format("en","stockingSizeSegment","S",3) == "S · 3"` |

## Playtest (Studio, via playtester; queued for CM2-RC5)
1. Open stocking at a bay with trees (prompt `StockBay`): `StockingUI/StockingBar/SizeSmall`, `SizeMedium`, `SizeLarge` exist; the selected one has Outline thickness 2; a size with 0 trees has `KitDisabled`.
2. Press `Row` → `GapDown`, `Gap`, `GapUp` visible; Reason shows the row hint; press again → they hide.
3. Press `Store` → Place text "Return tree"; press `Done` → bar gone.
4. `probe "StockingUI"` → 0 problems; break-area bar (Lot Manager → Employees → Move break area) `probe "BreakAreaUI"` → 0.
5. Phone 667×317 readings → CM2-UIP.

## Acceptance
- Standard checks; headless 865/865 (863 + 2); `ui_scan` 0; `rojo build`.
- Tutorial targets `Place`/`Done` keep their names; no server, remote or `Stocking` rule change.

## Out of scope
New placement behaviour (row length, spacing range, Return rules stay as today).
