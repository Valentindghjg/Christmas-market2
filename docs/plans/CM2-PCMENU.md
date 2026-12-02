# CM2-PCMENU — Lot computer menu as a centred Lot Manager-style panel

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
"Use computer" opens a big centred Lot Manager-style window instead of the small tray.

## Source of truth
- DECISION_LOG 2026-12-02 "centred windows…"; backlog (a)–(d); screenshot `04_*`; CM2-UICENTER centring; A5.
- Planner rulings (minor):
  - The Settings tile keeps the KID2 Settings page (Saves, Team, Finder, Music, Back) in the same window. (d) "Settings opens the Sound panel" means Settings, then the Music tile.
  - Title "Lot computer" on both pages.
  - Escape stays Roblox's menu key. Close works by the corner close, gamepad ButtonB, or walking away.

## Implementer tier
Tier: M. Reason: client layout and state across four modules; no save, money or remote change.

## Skill checks
- roblox-gui: the window lies inside the gui with all gaps ≥ `m.margin`. Centred: \|top−bottom\| ≤ 8 and \|left−right\| ≤ 8, with the desktop plaque overhang counted.
- roblox-gui: reflow, never shrink. Tiles ≥ 140 (desktop) or ≥ 88 (phone), text ≥ `HudTextMin`, taps ≥ 44x44 with no overlap. The layout re-runs in `onLayout`.
- roblox-input: ButtonB through `BindActionAtPriority` only while open. Act on `Begin` and return `Sink`.
- roblox-localization: key `computerMenuTitle` in both tables; no literal text.

## Files
| File | Change |
|---|---|
| `src/shared/UiTheme.lua` | `ComputerMenu`, `computerMenuLayout`, `computerTileArt`, `findByPath`. Delete `computerTrayLayout`, `TrayLayout`, `ComputerPage.ComputerCloseButton`. |
| `src/client/UiKit.lua` | Tray becomes a window: menu tiles, corner close, ButtonB; the rail hides while open. |
| `src/client/UiController.client.lua` | The pills hide while open. |
| `src/client/Tutorial.client.lua` | The lookup uses `findByPath`. |
| `src/shared/Localization.lua` | `computerMenuTitle` = "Lot computer" (en), "Lot-Computer" (de). |
| `tests/studio/Cases/UiTheme_Test.lua` | 2 tests updated, 3 new. |

## Data and config (PROVISIONAL)
```
UiTheme.ComputerMenu = {
  regular = { tile = 180, minTile = 140, gap = 20, pad = 12, edge = 12, titleH = 30, titleGap = 16, text = 20 },
  compact = { tile = 96,  minTile = 88,  gap = 10, pad = 12, edge = 8,  titleH = 44, titleGap = 8,  text = 14 },
  iconShare = 0.6, iconTopShare = 0.08, close = 44, labelPad = 4,
  art = { LotManagerButton = "tile_lotmanager", ComputerSettingsButton = "tile_settings" },
  tutorialPath = { "HudRailUI", "ComputerTray", "LotManagerButton" },
}
export type ComputerMenuLayout = { panel: Box, title: Box, close: Box?, tiles: { Box }, tile: number,
  icon: number, iconTop: number, labelTop: number, text: number }
```

## Steps
1. **`UiTheme.computerMenuLayout(m, count): ComputerMenuLayout`.** `panel` is in screen space. `title`, `close` and `tiles` are relative to the content box (inside `pad`).
   - Setup: `n = max(0, floor(count))`, `k = max(n,1)`, `c = compact or regular`, `over = if m.compact then 0 else Festive.plaqueOverhang`.
   - Available space: `availW = W − 2·margin − 2·pad − 2·edge` and `availH = H − 2·margin − over − 2·pad − titleH − titleGap − edge`.
   - Grid: `cols = clamp(floor((availW+gap)/(c.tile+gap)), 1, k)` and `rows = ceil(k/cols)`.
   - Tile: `tile = max(minTile, min(c.tile, floor((availW−(cols−1)·gap)/cols), floor((availH−(rows−1)·gap)/rows)))`.
   - Content: `gridW = cols·tile+(cols−1)·gap`, `contentW = 2·edge+gridW`, `contentH = titleH+titleGap+rows·tile+(rows−1)·gap+edge`.
   - Panel: `w = contentW+2·pad`, `h = contentH+2·pad`, `panel = box(floor((W−w)/2), over+floor((H−over−h)/2), w, h)`.
   - Tile i ≤ n, last row centred:
     - `row = (i−1)//cols`, `col = (i−1)%cols`, `inRow = min(cols, n−row·cols)`.
     - `x0 = edge + floor((gridW − inRow·tile − (inRow−1)·gap)/2)`.
     - Box: `box(x0+col·(tile+gap), titleH+titleGap+row·(tile+gap), tile, tile)`.
   - `title = box(0, 0, contentW − (if compact then 52 else 0), titleH)`.
   - `close` = `box(contentW−44, 0, 44, 44)` on phones, nil on desktop.
   - Icon and label: `icon = floor(tile·iconShare)`, `iconTop = floor(tile·iconTopShare)`, `labelTop = iconTop+icon+labelPad`, `text = c.text`.
2. **`computerTileArt(name, pieces): string?`** returns `art[name]` if `pieces` has that piece, else nil.
   **`findByPath(root: any, path: {string}): any`** walks `FindFirstChild` and returns nil at the first missing step.
   - Remove locals that become unused only if selene flags them.
3. **UiKit `ensureRail`.** The tray keeps `Name = "ComputerTray"` and its HudRailUI parent, with `colors.Panel` and `Active = true`.
   - Drop `UiKit.corner` and `panelDecor`; add `UiKit.window(tray)`, then `UiKit.padding(tray, 12)`.
   - Title: `UiKit.label(tray, "Title", localized("computerMenuTitle"), TextSize.Title)`, then `UiKit.headerBand(title, "lotmanager", "center")`.
   - Close: `UiKit.button(tray, "ComputerCloseButton", localized("closeGlyph"), colors.Sand)`, AnchorPoint (1,0), Position `UDim2.new(1,0,0,0)`, Size 44x44.
     - Then `setButtonKind(close, "close")` and `cornerClose(close)`; `onActivated` calls `setComputerOpen(false)`.
   - Drop the Close `addComputerNav`. The Back nav gets icon `"chevronleft"`.
   - Delete `PanelDecor`, `newPanelGarland`, `placePanelGarland` and `dropTileStyle`. `placeRailButtons` loses `tiles` and the list branch.
4. **UiKit `applyRail`.**
   - `frame.Visible = not railHidden and not computerOpen`.
   - Tray block:
     - `menu = UiTheme.computerMenuLayout(m, #visibleTray)`.
     - The tray takes `menu.panel`, the title takes `menu.title`.
     - `placeMenuTiles(visibleTray, menu, m.compact)`.
     - `tray.Visible = computerOpen and not railHidden`.
   - In the `computerNotified` change block, before the listeners:
     - Open: `ContextActionService:BindActionAtPriority("CM2ComputerClose", fn, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)`. `fn` on `Begin` → `setComputerOpen(false)` and `Sink`; else `Pass`.
     - Closed: `UnbindAction`.
5. **UiKit `placeMenuTiles`.** Per button: position and size from `menu.tiles[i]`, `TextScaled = true`, `placeTapArea(button, nil)`, then `styleMenuTile`.
   - **`styleMenuTile`** is idempotent on `TileStyle = "Menu:<tile>:<compact>"`.
     - Clear: `clearIcon`, destroy `IconInset`/`Badge`/`TileArt`, `IconOwnPad` nil.
     - `TileInset`: Top `labelTop`, Bottom `labelPad`, Left/Right 4.
     - With `RailIcon` set: `iconBadge(button, icon, menu.icon, "Gold")`, AnchorPoint (0.5,0), Position `UDim2.new(0.5,0,0,iconTop−labelTop)`.
     - ImageLabel `TileArt` on the same box: Fit, transparent, `zLayer.icon`, not Active or Interactable.
     - Text: `text`, `DarkText`, centred. `RailTextLimit` Max `text`, Min `HudTextMin`.
     - Snow cap as in `styleTile`. The button keeps its own skin (today's cream look). Then `applyTileArt(button)`.
   - **`applyTileArt`**: `art = computerTileArt(button.Name, UiAssets.Pieces)`, `content = art and UiSkins.content(art)`.
     - `TileArt.Visible = content ~= nil`, `Image = content or ""`, `ImageColor3 = colors.ArtTint`, `Badge.Visible = content == nil`.
     - Bind `UiSkins.onReady` once per button (weak table).
   - `styleTile` also destroys `TileArt`.
6. **UiController.** `updateChrome`: `hud.Visible = not hide and not UiKit.isComputerOpen()`. The `onComputerToggled` listener calls `updateChrome()` instead of `updateGoal()`; the rest stays.
7. **Tutorial.** `lotManagerButton()` keeps the `isComputerOpen` guard, then `return guiObject(UiTheme.findByPath(playerGui, UiTheme.ComputerMenu.tutorialPath))`.

## Tests (headless)
| Test (UiTheme_Test) | Asserts |
|---|---|
| puts the computer buttons on their pages | The string has no `ComputerCloseButton=Main`. The `computerTrayLayout` part is gone. |
| places the panel garland | The `{3,5}` tray panels are gone; the rest is unchanged. |
| computer menu is centred and fits (CM2-PCMENU) | Sizes: `traySizes()`, PHONES, 1565x672, 1024x652, 720x520, 844x390; counts 0..5. `#tiles == n`. The window (desktop: panel grown by the overhang) has gaps ≥ margin, \|top−bottom\| ≤ 8 and \|left−right\| ≤ 8. Tiles lie inside the content box (`panel.w−24` x `panel.h−24`) and overlap neither each other nor `title`/`close`. Tile ≥ 140 (desktop) or ≥ 88 (phone). `icon ≥ 0.55·tile`. `tile−labelTop−labelPad ≥ text`. `hudTextWidth("Lot Manager", HudTextMin) ≤ tile−8`. At 1920x1022 with n=2: tile 180 and panel.w 428. |
| computer tile art falls back to the glyph (CM2-PCMENU) | LotManager with `{}` → nil. With `{tile_lotmanager={id=1}}`: LotManager → "tile_lotmanager", Settings → nil. `SavesButton` → nil. |
| tutorial finds the Lot Manager tile (CM2-PCMENU) | The path is `HudRailUI/ComputerTray/LotManagerButton`, and `ComputerPage.LotManagerButton == "Main"`. `findByPath` on a fake `FindFirstChild` tree returns the leaf, and nil without `ComputerTray`. |

## Playtest (Studio, via playtester)
Studio now: no (layout only; needs PC-22/PC-14). The reviewer queues P1 and P2 in "Studio-Test ausstehend".
1. **P1** (desktop):
   - `usecomputer` returns `open` true.
   - The ComputerTray plus `TitlePlaque` gaps are equal ±8 within the ScreenGui.
   - `HudRailUI.Rail` and `ChristmasMarketUI.Hud` are hidden. `LotManagerButton` is ≥ 140 px.
   - The `LotManagerButton` press opens the Lot Manager, and the tray closes.
   - Settings, then `MusicButton`, opens `MusicPanel`.
   - `ComputerCloseButton` closes the tray, and Rail and Hud show again.
   - The tutorial arrow sits on the tile.
   - `probe ""` returns 0. Compare the screenshot with 04. `runPlaytest {mode="smoke"}` PASS.
2. **P2** (PC-14): the same readings at 844x390 and 667x317.

## Acceptance
- `lune run tools/check.luau` PASS, `1063/1063` (1060 + 3); `ui_scan.luau` 0 hits.
- Backlog (a)–(c) are proved headless; (d) is queued (P1/P2).

## Out of scope
Batch 5 art and snow caps (CM2-ADVTILE); Escape; gamepad focus; server.
