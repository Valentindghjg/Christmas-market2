# CM2-VIBE4e — Windows: icon headers, tab icons, close and key actions

Written by: `planner` (Opus 5.5). Implemented by: `implementer`. Reviewed and committed by: `reviewer`. Part 5 of 5 of CM2-VIBE4; depends on CM2-VIBE4b (can run before or after c and d). Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Every window has the same header: an icon, the title and a thin rule, with a Close button carrying the close icon. The Lot Manager tabs carry icons, and the selected tab gets a caramel icon. Navigation and claim actions get icons; empty states read as quiet muted lines.

## Source of truth
Backlog CM2-VIBE4 Accept (a), (b), (d); owner chat 2026-11-28 ("consistent window header + close", "Lot Manager tabs with icons", "clear empty, disabled and selected states"). Kit from CM2-VIBE4a/b.

## Implementer tier
Tier: S. Reason: applies the existing kit calls (`headerBand`, `setIcon`, `setIconAccent`) at listed call sites; one data field; no layout math.

## Skill checks
- gui: icons sit next to unchanged text (text fallback); buttons wrap their text instead of clipping; `probe` 0 on every window.
- gui: selected tab = Selected fill + 2 px Header outline + indicator + caramel icon (not colour alone).
- gui: no box sizes change; tap targets stay ≥ 44 px.
- localization: no new strings.
- luau: no literal colours or sizes (`ui_scan` 0).

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | `TabDef.icon` |
| src/client/UiKit.lua | Change | `headerBand(title, iconName?)`, `listStatus` colour |
| src/client/LotManager.lua | Change | tab icons, header, close |
| src/client/{AdventPanel, EventShopPanel, Music.client, PlotPicker, QuestPanel, SavePicker.client, ShopPanel.client, TeamPanel.client, TeammateFinder.client}.lua | Change | header icon, close and action icons |
| tests/studio/Cases/UiIcons_Test.lua | Change | tab icon test |

## Data and config
- `export type TabDef` gains `icon: string`. `UiTheme.LotManagerTabs` icons: Supplier supplier, Catalog catalog, Pricing pricing, Employees employees, Land land, Analytics analytics.
- Window header icons (the `headerBand` call per file):

| File | Title label | Icon |
|---|---|---|
| LotManager | Title | lotManager |
| ShopPanel | Title | shop |
| QuestPanel | Title | quests |
| AdventPanel | Title | advent |
| EventShopPanel | Title | event |
| Music | Title | music |
| SavePicker | Title | saves |
| SavePicker | confirmTitle | trash |
| TeamPanel | Title | team |
| TeammateFinder | Title | finder |
| PlotPicker | Title | land |

- Button icons, all with `UiKit.setIcon(button, icon, "left")`:

| File | Button | Icon |
|---|---|---|
| LotManager | CloseLotManager | close |
| Advent, Event, Music, Quests | CloseButton | close |
| Shop, TeamPanel, TeammateFinder | Close | close |
| SavePicker | BackToGame | chevronLeft |
| SavePicker | ConfirmDelete | trash |
| SavePicker | Play (row button) | play |
| PlotPicker | Choose, Yes | check |
| PlotPicker | No | close |
| QuestPanel | DailyClaimButton | gift |
| QuestPanel | ClaimButton (quest row) | check |

## Steps
1. UiKit `headerBand(title: TextLabel, iconName: string?)`: after the 4a body, if `iconName` is given, call `UiKit.setIcon(title, iconName, "left")`; it reuses `HeaderInset`, so PaddingLeft becomes pad + icon + gap.
2. Pass the header icon from the first table at every existing `headerBand` call.
3. Add a `setIcon` call right after each button in the second table is created. For row buttons (SavePicker Play, Quest ClaimButton), add it inside the row builder, so every row gets one.
4. LotManager tabs:
   - After creating each tab button, call `UiKit.setIcon(tabButton, tab.icon, "left", false)`.
   - In `applyLayout(m, box)`, re-run it with `m.compact` when the tab's attribute `IconCompact` differs, then set `IconCompact = m.compact`.
   - In `updateTabs`, call `UiKit.setIconAccent(tabButton, selected)` beside `setSelected`.
5. UiKit `listStatus`: `value.TextColor3 = colors.Muted`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiIcons_Test | Lot Manager tabs have icons (new) | every `UiTheme.LotManagerTabs[i].icon` is a string and `UiIcons.get(icon) ~= nil` |

## Playtest (Studio, via playtester; queued for CM2-RC5)
1. Open each window from the rail (Lot Manager, Shop, Quests, Advent if open, Event if active, Saves, My team, Find players, Music): each `Title` has a child `Icon`; `probe ""` → 0 problems with that window open.
2. Lot Manager: press `Tab_Pricing` → its `Icon` parts are Gold, `Tab_Supplier`'s are DarkText.
3. Tutorial (fresh save, `resetTutorial`): the arrow still targets `LotManagerButton`, then `Tab_Supplier` and `AddRecommended`/`OrderTrees` (names unchanged).
4. Phone readings → CM2-UIP.

## Acceptance
- Standard checks; headless 866/866 (865 + 1); `ui_scan` 0; `rojo build`.
- No server, remote, save or layout-math change. After this part CM2-VIBE4 Accept (a)–(f) are met headlessly; the Studio parts wait for CM2-RC5 and the phone parts for CM2-UIP.

## Out of scope
Glyph-only buttons keep their glyph and get no icon: PlotPicker Prev/Next (◀ ▶) and Music Down/Up (- +).
New window layouts or merged windows; tutorial copy.
