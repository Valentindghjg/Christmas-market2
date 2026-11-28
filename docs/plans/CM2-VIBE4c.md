# CM2-VIBE4c — Status card and rail hierarchy

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed and committed by: `reviewer`. Part 3 of 5 of CM2-VIBE4; depends on CM2-VIBE4b. Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The top-right pills become one status card: cash, reputation, day with clock, and the lot state, with the company and plot line below. The rail gets icons, a clear primary group (Lot Manager, Shop, Quests, Event, Advent) above a quieter secondary group, and marks the window that is open. "Team" and "Teammates" become "My team" and "Find players" (grouped, not merged).

## Source of truth
Backlog CM2-VIBE4 Accept (a), (b), (d), (e); owner chat 2026-11-28 (no hierarchy, Team/Teammates duplicate). Not merged: TeamPanel and TeammateFinder are separate client scripts with separate modal IDs; merging them would rewire two windows without changing what the player can do, so they stay two entries that sit next to each other (orders 60, 70) with distinct names. No Open/Closed switch: the server has no open/close action (the chip mirrors `CompanyReady`/`CompanyError`), and remotes are out of scope, so the card shows the state as a read-only badge.

## Implementer tier
Tier: M. Reason: HUD card composition, a clock bound to Lighting, rail tier styling and active state through the modal coordinator.

## Skill checks
- gui: the card stays inside the existing `hud` box (442×74 baseline kept); chips keep their names (`CashLabel`, `ReputationLabel`, `DayLabel`, `LotStatusLabel`, `SaveStatus`) for the probe readings and CM2-S2.
- gui: rail buttons stay 44 px high; the layout math is unchanged; text wraps rather than clips (`probe` 0).
- gui: the state is never colour alone (dot plus word; active rail = fill plus outline plus caramel icon).
- input: key U (hide HUD) and M (Lot Manager) unchanged.
- localization: new keys in en and de; numbers stay player text (`AutoLocalize = false`).

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | chip widths, `clockText` |
| src/shared/Localization.lua | Change | `hudDayClock`; labels |
| src/client/UiKit.lua | Change | `shadow`, rail icons/tiers/active |
| src/client/UiController.client.lua | Change | status card |
| src/client/{ShopPanel.client, QuestPanel, EventShopPanel, AdventPanel, SavePicker.client, TeamPanel.client, TeammateFinder.client, Music.client}.lua | Change | pass the icon name to `addRailButton` |
| tests/studio/Cases/UiTheme_Test.lua, Localization_Test.lua | Change | |

## Data and config
- `CHIP_DEFS` widths: Cash 116, Reputation 72, Day 136, Lot 100 (sum 424 plus 3 × 6 gaps = 442 = `FULL_STRIP_WIDTH`, unchanged).
- `function UiTheme.clockText(clockTime: number): string`: `h = math.floor(clockTime) % 24`, `m = math.floor((clockTime % 1) * 6) * 10`, returns `string.format("%d:%02d", h, m)` (24 h, 10-minute steps so the text does not tick every frame).
- Localization en/de: `hudDayClock = "Day %d · %s"` / `"Tag %d · %s"`; `teamButton = "My team"` / `"Mein Team"`; `finderButton = "Find players"` / `"Mitspieler finden"`. The other keys stay (`hudReputation` stays defined but is no longer used).
- Rail tiers: order < 50 → primary (fill Panel, font `fontFace("Title")`, TextSize Body, or Small when the box is narrower than 100 px); order ≥ 50 → secondary (fill Row, font `fontFace("Light")`, TextSize Small).
- Rail icons (name → icon): LotManagerButton lotManager, ShopButton shop, QuestsButton quests, EventButton event, AdventButton advent, SavesButton saves, TeamButton team, FinderButton finder, MusicButton music, HideHudButton hideHud (showHud while hidden).
- Modal → rail button: LotManager → LotManagerButton, Shop → ShopButton, Quests → QuestsButton, Event → EventButton, Advent → AdventButton, Team → TeamButton, Finder → FinderButton, Music → MusicButton.

## Steps
1. UiKit `shadow(frame: GuiObject): Frame`:
   - Builds a `backdrop` sibling `<Name>Shadow` (ZIndex frame−1, `ShadowTransparency`) with UICorner `CornerRadius.Panel`.
   - Mirrors AnchorPoint, Size and Position + `ShadowOffset`, as `window` does; `Visible` follows `frame.Visible` with no fade; destroyed with the frame. `window` stays as it is.
2. UiKit rail:
   - `addRailButton(name, textKey, order, iconName: string?)` stores the icon name (attribute `RailIcon`) and sets the tier fill with `setFill`.
   - In `applyRail`, per visible button: re-run `UiKit.setIcon(button, icon, "left", m.compact)` when the attribute `IconCompact` differs from `m.compact`, then set the attribute; set the tier font and TextSize (this replaces today's TextSize line).
   - Add `applyRailActive()`. `held = UiKit.heldModal()`; for every rail button `active = MODAL_RAIL[held] == button.Name`; then `setFill(button, if active then colors.Selected else tier fill)`, `setSelected(button, active)`, `setIconAccent(button, active)`.
   - Call it at the end of `applyRail` and from `UiKit.onModalsChanged`, connected once in `ensureRail`.
   - Pass the icon names from the table in every `addRailButton` call (UiController for LotManager and HideHud, the eight panels for theirs).
3. UiController card:
   - `hud`: BackgroundColor3 Panel, BackgroundTransparency 0, `UiKit.card(hud)`, then set its `Corner` child's CornerRadius to `UDim.new(0, UiTheme.CornerRadius.Panel)`; `UiKit.shadow(hud)`.
   - `chip()`: BackgroundTransparency 1, no `UiKit.card`, `TextScaled = true` with a UITextSizeConstraint `ChipSize` (Max `TextSize.Chip`, Min 12).
   - Icons with `setIcon(label, icon, "left", true)`: CashLabel cash, ReputationLabel reputation, DayLabel day.
   - LotStatusLabel gets a UIPadding with PaddingLeft 22, `TextXAlignment` Left and a child Frame `StateDot`: 8×8, AnchorPoint (0, 0.5), Position `UDim2.new(0, -14, 0.5, 0)`, UICorner 0.5 scale. Its colour is Valid for open, Gold for paused and Muted for closed, set where `updateReady` sets the text.
4. UiController dividers. Frames `Divider1..3` are children of `hud`: 1×20 px at y 8, Outline colour, one centred in each 6 px gap between shown chips (`x = box.x - 3`); unused dividers are hidden. A Frame `StatusRule` sits at (8, 40), `hud.w − 16` × 1. All are placed in the existing `onLayout`.
5. SaveStatus: BackgroundTransparency 1; drop its `UiKit.card` call; TextColor3 Muted. Everything else stays.
6. Reputation chip text: `tostring(math.floor(summary.reputation))`.
7. Day chip with clock:
   - Keep `local currentDay: number? = nil`, set in `renderChips` (nil when the summary is not a table or `day` is not a number).
   - `updateDayChip()`: `hudDayUnknown` when nil, else `localizedFormat("hudDayClock", currentDay, UiTheme.clockText(Lighting.ClockTime))`; it assigns only when the text changed.
   - Call it from `renderChips` and from `Lighting:GetPropertyChangedSignal("ClockTime")`. UiController only reads Lighting; `DayNight.client.lua` is not touched.
8. Hide HUD: in `setHudHidden`, also `UiKit.setIcon(hideHudButton, if hidden then "showHud" else "hideHud", "left", currentMetrics.compact)`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | clock text (new) | 0 → "0:00"; 14.5 → "14:30"; 23.99 → "23:50"; 24.2 → "0:10" |
| UiTheme_Test | HUD chips fill the strip (new) | on the 1920×1022 metrics chip widths are 116, 72, 136, 100 and the strip is 442 |
| Localization_Test | has every HUD and Lot Manager key in English and German | add `hudDayClock`; `format("en","hudDayClock",2,"14:30") == "Day 2 · 14:30"` |
| UiTheme_Test | existing HUD, rail and baseline tests | unchanged and PASS |

## Playtest (Studio, via playtester; queued for CM2-RC5)
1. Smoke; then `probe ""` → 0 problems; `statusTop > chipsBottom`.
2. Read `ChristmasMarketUI/Hud/DayLabel.Text`: matches `Day <n> · <h>:<mm>` and changes within 60 s.
3. Press `HudRailUI/Rail/ShopButton` → ShopButton fill = Selected and its `Icon` parts are Gold; close → Panel.
4. Press `HudRailUI/Rail/HideHudButton` twice → its `Icon` attribute `IconName` goes hideHud → showHud → hideHud; HUD and snow behave as in CM2-V2-HIDE.
5. Phone readings (667×317, 666×374) → CM2-UIP.

## Acceptance
- Standard checks; headless 863/863 (861 + 2); `ui_scan` 0; `rojo build`.
- Phone baselines unchanged; no remote, server or `DayNight` change.

## Out of scope
A lot open/close switch (needs a server action: follow-up for the backlog, owner call if wanted); merging the Team and Finder windows.
