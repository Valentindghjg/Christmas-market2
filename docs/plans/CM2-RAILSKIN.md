# CM2-RAILSKIN — every rail button in the festive style

Written by: `planner` (Opus 5.5). Implemented by: `implementer`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
All rail buttons (Lot Manager, Shop, Quests, Event, Advent, Saves, My team, Find players, Music, Hide HUD) look the same: FredokaOne, round Sand icon badge, snow cap, Panel fill.

## Source of truth
Owner bug report 2026-11-28 late evening (live Play screenshot): "all the same, festive". It overrides the CM2-VIBE4e tier split (plan VIBE4e step "Tiers": order ≥ 50 = Row fill, font Light, no badge, no snow), which was a planner choice, not an owner decision.
Cause: `UiKit.lua` `RAIL_PRIMARY_BELOW = 50`, used by `tierFill`, `styleRailButton`, `applyRail` and `addRailButton`. No icon is missing: `icon_saves`, `icon_team`, `icon_findplayers`, `icon_music`, `icon_hide` (also `calendar`, `event`) all have uploaded ids in `src/shared/UiAssets.lua`. No new uploads.

## Implementer tier
Tier: S. Reason: client UI styling in one module plus one pure UiTheme helper; no save, money, remote or server change.

## Skill checks
- gui: rail buttons stay 44 px high; `UiTheme.hudLayout` box math unchanged; `probe ""` 0 problems (text fit, ClipInset, `fitsScroll` with `RailScrollBar` 4).
- gui: active state never colour alone: Selected fill + 2 px outline + accent badge (unchanged `applyRailActive`).
- gui: phone overflow cells (< 100 px wide) shrink text by `TextScaled` with a size limit, never clip; reflow is unchanged.
- localization: no new keys; labels stay `UiKit.localized(textKey)`; English-only launch.
- no `rbxassetid` in `src/client` (`ui_scan` 0); icons only via `UiSkins.content("icon_" .. name)`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/client/UiKit.lua` | Change | one rail style |
| `src/shared/UiTheme.lua` | Change | `RailFullWidth`, `railTextSize` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 2 tests |

## Data and config
`UiTheme.lua`, next to `UiTheme.RailScrollBar`:
- `UiTheme.RailFullWidth = 100` (PROVISIONAL; the existing `b.w >= 100` threshold).
- `UiTheme.RailTextMin = 9` (PROVISIONAL).
- `function UiTheme.railTextSize(width: number): number` returns `TextSize.Body` (15) if `width >= RailFullWidth`, else `TextSize.Small` (13).

## Steps
1. `UiKit.lua`: delete `RAIL_PRIMARY_BELOW`, its comment and `tierFill`. In `applyRailActive`, the inactive fill is `colors.Panel`.
2. `styleRailButton`: always `UiKit.setIcon(railButton, icon, "left", compact, "Sand")` and `UiKit.snowCap(railButton, 10 * (if compact then skinTheme.compactDecor else 1))`.
3. `addRailButton`: drop `primary`; fill `colors.Panel`; `FontFace = UiTheme.fontFace("Title")`; `TextSize = UiTheme.TextSize.Body`. Add once a `UITextSizeConstraint` named `RailTextLimit` with `MaxTextSize = UiTheme.TextSize.Small`, `MinTextSize = UiTheme.RailTextMin`, parented to the button before `styleRailButton` (the KitText proxy clones it). Update the doc comment above it: "iconName ... puts an icon badge and snow on the tile" (no primary group).
4. `applyRail` loop: `railButton.TextSize = UiTheme.railTextSize(b.w)` and `railButton.TextScaled = b.w < UiTheme.RailFullWidth`. The `IconCompact` restyle condition stays.
5. Do not touch `hudLayout`, `RailInset`, `RailScrollBar`, `ClipInset`, `probeRail`, `MODAL_RAIL`, localization or the callers of `addRailButton`.
6. Grep afterwards: `rg 'RAIL_PRIMARY|fontFace\("Light"\)' src/client/UiKit.lua` must match only the `textBox` line (2069 today).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | rail text size (new) | `railTextSize(136) == 15`, `railTextSize(100) == 15`, `railTextSize(99) == 13`, `railTextSize(72) == 13` |
| UiTheme_Test | rail badge leaves text room (new) | every MATRIX size, counts 6, 8 and 9: each `hudLayout(m, n).railButtons` box with `w >= RailFullWidth` has `w - pad - (left + badgePad) - gap >= 80` (`UiTheme.Icon`, the Compact values when `m.compact`) |
| UiTheme_Test | existing HUD and rail tests | unchanged, PASS |

## Playtest (Studio, via playtester)
**The owner is in Studio Play himself. The playtester must not stop, restart or start a play session, must not change the viewport or device emulation, and must not press buttons.** Read-only client reads and a screenshot only.
1. Check the running session uses the new code: `HudRailUI/Rail/SavesButton.FontFace.Family` contains `FredokaOne`. If not (old Play started before the sync), record BLOCKED "owner session predates the change" and add the steps below to "Studio-Test ausstehend"; do not restart.
2. For every visible GuiButton child of `HudRailUI/Rail`: FontFace family FredokaOne (button and its `KitText`); `IconBadge/Icon` is an ImageLabel with a non-empty `Image`; `SnowCap/SnowMid` exists with a non-empty `Image`; `BackgroundColor3` equals Panel unless it is the active button. Report a table: name, font, icon, snow.
3. `StudioUiHook:Invoke("probe", "HudRailUI")` → 0 problems.
4. Screenshot of the left rail; describe the ten buttons.
5. Queue (not in the owner's session): 1024x710 and phones 667x317, 666x374 → `probe "HudRailUI"` 0, no clipped label (→ CM2-UIP).

## Acceptance
- `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` = previous count + 2, all pass; `ui_scan` 0; `rojo build`.
- Every rail button has FredokaOne, an icon badge and a snow cap; probe 0 at desktop size.

## Out of scope
New icons or uploads; rail order, sizes or layout; other windows' fonts; German label fit (English-only launch).
