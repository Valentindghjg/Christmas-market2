# CM2-VIBE4e — HUD: status sign, rail tiles, mini cards, toast

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed/committed by: `reviewer`. Part 5 of 7 of CM2-VIBE4; needs VIBE4d. Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`. Carries the logic of the old VIBE4c (status card, clock, rail tiers and active state, labels) in the v2 look.
Rule: everything below is decided; if something is missing, the implementer stops and reports.

## Goal
Top right a wooden status sign with a snow cap: cash, reputation and day with clock, each in a caramel icon badge, a read-only Open pill, and company and plot below. The rail shows chunky tiles with icon badges and snow on the primary group (Lot Manager, Shop, Quests, Event, Advent), a quieter secondary group, and marks the open window. "My team" and "Find players" (kept as two windows). Below the sign two reminder cards (Advent calendar, Daily reward) appear while something can be claimed. The toast is a pill with a sage badge.

## Source of truth
Owner chat 2026-11-28 (no hierarchy, Team/Teammates duplicate; v2 Figma frame "v2 HUD — placing trees"); `assets/ui/src/ui_v2_spec.md` Status sign, Rail tile, Mini cards, Toast. Not merged: TeamPanel and TeammateFinder stay separate scripts and modals (orders 60, 70). No Open/Closed switch: the server has no such action; the pill mirrors `CompanyReady`/`CompanyError`. Layout boxes stay (HUD 442×74, chip row on top, status line below: v2 puts company first, but the CM2-UI3 baselines win).

## Implementer tier
Tier: M. Reason: HUD composition, clock bound to Lighting, rail tier and active state through the modal coordinator, a new layout function with tests.

## Skill checks
- gui: HUD box and chip names unchanged (`CashLabel`, `ReputationLabel`, `DayLabel`, `LotStatusLabel`, `SaveStatus`); rail buttons 44 px, layout math unchanged; `probe` 0.
- gui: state never colour alone: the pill has a word; active rail = active skin + 2 px outline value + accent badge.
- gui: mini cards only on non-compact screens, never over the toast or tutorial bar (layout drops them), hidden while a modal is held.
- input: keys U (hide HUD) and M (Lot Manager) unchanged; mini cards press the existing rail handlers.
- localization: keys below in en and de; numbers stay player text (`AutoLocalize = false`).

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | chip widths, `clockText`, `miniCardBoxes` |
| src/shared/Localization.lua | Change | keys |
| src/client/UiKit.lua | Change | rail tiers, icons, active state, `pressRail` |
| src/client/UiController.client.lua | Change | sign, clock, mini cards |
| src/client/WorldLabels.client.lua | Change | toast pill |
| src/client/{ShopPanel.client, QuestPanel, EventShopPanel, AdventPanel, SavePicker.client, TeamPanel.client, TeammateFinder.client, Music.client}.lua | Change | icon name in `addRailButton` |
| tests/studio/Cases/UiTheme_Test.lua, Localization_Test.lua | Change | |

## Data and config
- `CHIP_DEFS` widths: Cash 116, Reputation 72, Day 136, Lot 100 (sum 424 + 3·6 = 442, unchanged).
- `UiTheme.clockText(clockTime: number): string`: `h = math.floor(clockTime) % 24`, `m = math.floor((clockTime % 1) * 6) * 10`, `string.format("%d:%02d", h, m)`.
- `UiTheme.MiniCard = { width = 220, height = 60, gap = 10, top = 14 }`. `UiTheme.miniCardBoxes(m: Metrics, count: number): { Box }`: compact → `{}`; else box i at `x = hud.x + hud.w − width`, `y = hud.y + hud.h + top + (i−1)(height + gap)`; returns `{}` when any box overlaps `hudLayout(m, 0).toast`, `tutorialBarLayout(m).frame` or leaves the screen.
- Localization en / de: `hudDayClock` "Day %d · %s" / "Tag %d · %s"; `teamButton` "My team" / "Mein Team"; `finderButton` "Find players" / "Mitspieler finden"; `miniAdventTitle` "Advent calendar" / "Adventskalender"; `miniAdventSub` "%d doors to open" / "%d Türchen offen"; `miniDailyTitle` "Daily reward" / "Tagesbelohnung"; `miniDailySub` "Ready to claim" / "Bereit zum Abholen". `hudReputation` stays defined.
- Rail icons: LotManagerButton lotmanager, ShopButton shop, QuestsButton quests, EventButton event, AdventButton calendar, SavesButton saves, TeamButton team, FinderButton findplayers, MusicButton music, HideHudButton hide.
- Modal → rail: LotManager, Shop, Quests, Event, Advent, Team, Finder, Music → the button of the same feature.

## Steps
1. UiKit rail:
   - `addRailButton(name, textKey, order, iconName: string?)` stores attribute `RailIcon`. Below, `k = Skin.compactDecor` on compact screens, else 1.
   - Tiers: order < 50 primary: fill Panel, font Title, TextSize Body (Small below 100 px width), `setIcon(button, icon, "left", m.compact, "Sand")`, `snowCap(button, 10·k)`. Order ≥ 50 secondary: fill Row, font Light, TextSize Small, `setIcon` without badge.
   - In `applyRail` re-run `setIcon` when `IconCompact` differs from `m.compact`.
   - `applyRailActive()`: `active = MODAL_RAIL[UiKit.heldModal()] == button.Name`; `setFill(button, if active then Selected else tier fill)`, `setSelected`, `setIconAccent`. Called at the end of `applyRail` and from `onModalsChanged` (connected once in `ensureRail`).
   - `UiKit.pressRail(name: string)`: runs the `handlers` of that rail button (no-op when missing or hidden).
2. Pass the icon names in every `addRailButton` call.
3. Status sign (`hud`):
   - `BackgroundColor3 = Panel`, transparency 0; `UiKit.festive(hud, { garland = false, outset = Festive.ring·k, outsetBottom = 4 })` (wood ring fully outside the box except 8 px at the bottom; clear of the toast row).
   - `chip()`: transparent, no card, `TextScaled` with UITextSizeConstraint `ChipSize` (Max `TextSize.Chip`, Min 12).
   - `setIcon(label, icon, "left", true, "Primary")`: CashLabel cash, ReputationLabel reputation, DayLabel clock.
   - LotStatusLabel is the pill: `setCardKind(label, "tint", state)` with state Valid (open), Gold (paused), Muted (closed), set where `updateReady` sets the text; text Cream with `TextOutline`. Fallback fill = the state colour.
   - SaveStatus: transparent, no card, TextColor3 Muted.
4. Reputation text `tostring(math.floor(summary.reputation))`.
5. Day with clock: `currentDay: number?` set in `renderChips`; `updateDayChip()` sets `hudDayUnknown` or `localizedFormat("hudDayClock", currentDay, UiTheme.clockText(Lighting.ClockTime))` only when changed; called from `renderChips` and `Lighting:GetPropertyChangedSignal("ClockTime")`. `DayNight.client.lua` untouched.
6. Hide HUD: `setHudHidden` keeps the icon `hide` and updates the text as today.
7. Mini cards (UiController, in `gui`):
   - Buttons `MiniAdvent` and `MiniDaily` from `UiKit.button(gui, name, "", colors.Row)` with `UiKit.setButtonKind(button, "card")`, `snowCap(button, 10)`, `iconBadge` (calendar / gift, 36 px, fill Red) at (10, 12), labels `Title` (Body, DarkText) at (56, 8, w−64, 22) and `Sub` (Small, Muted) at (56, 32, w−64, 18).
   - Visible: Advent when `AdventButton` is visible and player attribute `AdventClaimable` > 0 (Sub `miniAdventSub` with that count); Daily when `DailyClaimable == true` (Sub `miniDailySub`); both hidden when `UiKit.heldModal() ~= nil` or no box. Boxes from `miniCardBoxes(m, shownCount)` in `onLayout` and on attribute/modal changes.
   - Press: `UiKit.pressRail("AdventButton")` / `UiKit.pressRail("QuestsButton")`.
8. Toast (WorldLabels): `setCardKind(toast, "pill")`; `iconBadge(toast, "place", 28, "Valid")` at (8, 8); UIPadding left 44. `animateToast` (VIBE4c step 10) fades it.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | clock text (new) | 0 → "0:00"; 14.5 → "14:30"; 23.99 → "23:50"; 24.2 → "0:10" |
| UiTheme_Test | HUD chips fill the strip (new) | 1920×1022: widths 116, 72, 136, 100; strip 442 |
| UiTheme_Test | mini cards stay clear (new) | every MATRIX size: compact → 0 boxes; else each box inside the screen, not overlapping hud, toast, tutorial bar or rail; 1920×1022 → 2 boxes for count 2 |
| Localization_Test | HUD and Lot Manager keys | add the keys above; `format("en","hudDayClock",2,"14:30") == "Day 2 · 14:30"` |
| UiTheme_Test | existing HUD, rail, baseline tests | unchanged, PASS |

## Playtest (Studio; queued for CM2-RC5)
1. Smoke; `probe ""` → 0; `statusTop > chipsBottom`.
2. `ChristmasMarketUI/Hud/DayLabel.Text` matches `Day <n> · <h>:<mm>` and changes within 60 s.
3. Press `HudRailUI/Rail/ShopButton` → its `IconBadge` tint Header; close → Sand.
4. `HideHudButton` twice → HUD and snow as in CM2-V2-HIDE.
5. With `DailyClaimable` true (fresh save): `ChristmasMarketUI/MiniDaily` visible; press → Quests opens and the card hides.
6. Phone readings (667×317, 666×374) → CM2-UIP.

## Acceptance
- Standard checks; headless = previous + 3; `ui_scan` 0; `rojo build`.
- Phone baselines unchanged; no remote, server or `DayNight` change.

## Out of scope
A lot open/close switch (needs a server action; owner call); merging Team and Find players.

## Fixes from VIBE4d (2026-11-28; do first)
| # | Change |
|---|---|
| F1 | `Dialogs.Shop`: `footerHeight = 0`, add `compactFooterHeight = 52`. `dialogLayout` desktop list: `h = ih - listTop - footerHeight - (if footerHeight > 0 then GAP else 0)`. `Dialogs.Finder.footerHeight` 198 → 148; TeammateFinder `HINT_BOTTOM = 0` (START 54, SIZES 104 follow). TeamPanel: `UiKit.onLayout(gui, ..)` sets NewCode and LeaveTeam `Size` to `UDim2.new(1, 0, 0, BUTTON_HEIGHT)` on desktop, `UDim2.new(0.5, -4, 0, BUTTON_HEIGHT)` on compact. Quest, Advent, Event, Music: same pattern for `Status`: desktop `UDim2.fromScale(1, 1)`, compact the current `UDim2.new(1, -(W + 8), 1, 0)`. |
| F2 | `UiTheme.Festive.plaqueClear = 12`. Header-row items beside the Title start at y `plaqueClear` on every screen: Shop `BoostLine` y 4 → 12 (ends 34 < 38); SavePicker `FindTeammates` y 0 → 12 (ends 56 < 60). `plotPickerLayout`: `local top = if m.compact then panel.y else panel.y - Festive.plaqueOverhang`; `tall = top >= 120 + 2*margin`; confirm y uses `top` in place of `panel.y` (both branches). |
| F3 | Compact Lot Manager tabs show text only: in LotManager's layout loop `if tab.icon and not m.compact then setIcon(..) else UiKit.clearIcon(tabButton) end`; new public `UiKit.clearIcon(target: GuiObject)` wraps the local `clearIcon`. Line 190: call `setIconAccent` only when `tabButton:GetAttribute("IconName") ~= nil`. |
| F4 | Single source: the ScreenGui attribute set by `onLayout`. Move `guiCompact` above `sliceScale`; `sliceScale` uses `guiCompact(target)`. In the skin builder replace the target `KitCompact` signal with `record.compactConnection: RBXScriptConnection?` bound to the ancestor ScreenGui's `KitCompact` signal (calls `updateSlice`), re-bound on `target.AncestryChanged` (in `skinConnections`); disconnect `compactConnection` wherever `skinConnections` are disconnected. Add the field to `SkinRecord`. |
| F5 | Rule-exact restored: lower bound back to `2*height + 2*listGap + 16` (304). Sizes `{1564,724}, {1024,724}, {1920,1022}`. Accepted cost (PROVISIONAL): at 1024x710 the list shows two rows and 10 px of a third (290 ≥ `2*height + listGap`, asserted). Comment above `UiTheme.Dialogs`: "from 724 px". |

Tests (headless, UiTheme_Test):
| Test | Asserts |
|---|---|
| picker list .. (changed) | F5 as above, plus the 1024x710 bound |
| desktop footers drop the Close strip (new) | 1920x1022: Shop `footer.h == 0`, `list.y + list.h == innerHeight`; Finder `footer.h == 148` |
| plaque clears header rows and the plot picker (new) | `plaqueHeight/2 - 12 + 2 <= plaqueClear`; every non-compact MATRIX size: `confirm.y + confirm.h <= panel.y - plaqueOverhang`, plaque box (centred, `panel.y - plaqueOverhang`, `plaqueMaxWidth`, `plaqueHeight`) inside the screen and clear of `hud` and `toast` |

Count: headless = 868 + 3 (VIBE4e) + 2 = **873**.

Acceptance (adds): `rg 'GetAttribute\("KitCompact"\)' src/client/UiKit.lua` matches only inside `guiCompact`. Playtest adds (RC5 queue): desktop Shop, Team, Finder show no empty strip; Shop BoostLine and Picker FindTeammates clear the plaque; 667x317 Lot Manager `probe ""` 0 with "Employees" whole.
