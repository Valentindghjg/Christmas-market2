# CM2-LIVEFIX1 — Live look fixes: VIP billboard, radio window, decor shop

Planner Opus 5.5; implementer `implementer-high`; branch `wip/CM2-LIVEFIX1` from `main` 885a36c7. Everything is decided; if something is missing, stop and report.

## Goal
VIP badge text fits its bar; radio tiles fill the window (Batch 21 art wired with fallback); decor shop grid fills the width with larger pictures, prominent price and "+X% customers" chip.

## Source of truth
Owner findings on live v598 (2026-12-06, PC 1920×1080); base-chat rulings: no schema bump, no new functions, no Claude-drawn pictures. Batch 21: `docs/art/OWNER_UI_PROMPTS.md` "Batch 21".

## Implementer tier
Tier: M. Reason: UI across a server label, three client panels and new shared layout math; no schema, money or remote changes.

## Skill checks
- gui: mobile first; check at phone 666×374 (gui 666×295 under the 58 px top bar). Reflow, don't shrink: radio 5 tiles → 3+2, decor 3 columns → 1.
- gui: pairs that show together must not overlap: decor chip vs Robux tag vs picture; radio Close vs tiles on phone.
- gui: layouts own repeated layout (UIGridLayout); cell sizes come from pure UiTheme functions tested headless.
- localization: VIP text may grow when auto-translated: TextScaled with a size constraint, no fixed width fit. No new strings.
- input: every radio tile and Buy button ≥ `UiTheme.MinTouch` (44 px) on phone.
- luau: keep `--!strict`; the radio onLayout destroys the old `Badge` before making a new one (no leak on resize or reopen).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `WorldLabels.Vip`, Radio dialog spec, `RadioTiles` + `radioTiles`, radio PendingArt/IconFallback, `DecorShopGrid` values + `decorShopCell` |
| `src/server/Services/WorldService.lua` | Change | `vipBadge` uses layout `Vip`, scaled text |
| `src/shared/GameConfig.lua` | Change | `Music.RadioChoices` icon names |
| `src/client/Radio.client.lua` | Change | grid of filling tiles with big icons, header icon |
| `src/client/DecorShopPanel.lua` | Change | cell size from `decorShopCell`, picture well, price pill, bigger chip |
| `src/client/DecorCratePanel.lua` | Change | same cell size function (shares the grid config) |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | tests below |

## Data and config (all PROVISIONAL look values)
- `UiTheme.WorldLabels.Vip = { w = 300, h = 34, textSize = UiTheme.TextSize.Body, wrap = false, height = 3, stagger = 0, maxDistance = 60 }` (after `Speech`).
- `UiTheme.Dialogs.Radio`: `maxWidth = 560` (was 440), `maxHeight = 240` (230), `footerHeight = 24` (52; desktop Close sits on the corner), add `compactFooterHeight = 52`, `minList = 120` (84); rest unchanged. Comment: "title, a grid of five choice tiles (CM2-LIVEFIX1)".
- `UiTheme.RadioTiles = { gap = 8, labelHeight = 28, iconPad = 8, minIcon = 24, maxIcon = 84 }`.
- Next to `IconFallback.decorshop` (UiTheme ~l.1380):
  `PendingArt.radiojolly/radiocalm/radiodreamy/radiomerry/radiooff/radioheader = "art_radio_jolly"/"art_radio_calm"/"art_radio_dreamy"/"art_radio_merry"/"art_radio_off"/"art_radio_header"`;
  `IconFallback.radiojolly = "music"`, `radiocalm = "tree"`, `radiodreamy = "night"`, `radiomerry = "gift"`, `radiooff = "close"`, `radioheader = "music"`.
- `GameConfig.Music.RadioChoices` icons: `radiojolly`, `radiocalm`, `radiodreamy`, `radiomerry`, `radiooff` (tracks, labels, order unchanged).
- `UiTheme.DecorShopGrid = { cell = 150, compactCell = 120, gap = 10, pictureShare = 0.55, bodyExtra = 90, badgeHeight = 34, maxCols = 3 }` (cell 168 gave 2 columns: the clip inset 8+8+6 was not subtracted).
- No ART_NAMES/manifest/UiAssets change: a piece missing in UiAssets gives the fallback glyph; ART_NAMES comes with the cut (now it would fail `ui_assets check`).

## Steps
1. **VIP badge** (`WorldService.vipBadge`): `billboard(adornee, "VipBadge", text, "Vip", height, {})`; then `label.TextScaled = true`; add `UITextSizeConstraint` (MaxTextSize = `UiTheme.WorldLabels.Vip.textSize`, MinTextSize = 10) and `UIPadding` (PaddingLeft/Right = 10) to the label. Key `vipBadge` text unchanged.
2. **`UiTheme.radioTiles(count: number, w: number, h: number, compact: boolean): (number, number, number, number)`** returns cols, cellW, cellH, iconPx: `cols = if compact then 3 else count`; `rows = math.ceil(count / cols)`; `cellW = math.floor((w - gap*(cols-1)) / cols)`; `cellH = math.floor((h - gap*(rows-1)) / rows)`; `iconPx = math.clamp(math.min(cellW - 2*iconPad, cellH - labelHeight - 2*iconPad), minIcon, maxIcon)`.
3. **Radio.client.lua**: title `UiKit.headerBand(title, "radioheader", "center")`. Replace the UIListLayout with a `UIGridLayout` (SortOrder LayoutOrder, FillDirection Horizontal, Horizontal/VerticalAlignment Center, CellPadding `RadioTiles.gap` both axes). Per choice: no `Size`, no `setIcon`; `button.TextYAlignment = Enum.TextYAlignment.Bottom`; keep a local `icons[track] = choice.icon`. `render()` keeps `UiKit.setSelected` only (drop `setIconAccent`). In the existing `UiKit.onLayout` callback: `box = UiTheme.dialogLayout(m, UiTheme.Dialogs.Radio).list`; `w, h = box.w, box.h` if box else `controls.AbsoluteSize`; `cols, cellW, cellH, iconPx = UiTheme.radioTiles(#RadioChoices, w, h, m.compact)`; set `CellSize = UDim2.fromOffset(cellW, cellH)`, `FillDirectionMaxCells = cols`; per button destroy child `Badge`, then `UiKit.iconBadge(button, icons[track], iconPx, "Header", "Cream")` with AnchorPoint (0.5, 0), Position `UDim2.new(0.5, 0, 0, RadioTiles.iconPad)`. Names `Choice<track>`, Studio hooks `useradio`/`radiopick` unchanged.
4. **`UiTheme.decorShopCell(inner: number, compact: boolean): (number, number, number)`** returns cols, cellW, cellH: `cols = UiTheme.decorShopColumns(inner, compact)`; `cellW = math.floor((inner - gap*(cols-1)) / cols)`; `cellH = cellW + bodyExtra`.
5. **DecorShopPanel and DecorCratePanel onLayout**: `local pad = UiTheme.clipPadding(SCROLL_BAR)`; `cols, cellW, cellH = UiTheme.decorShopCell(width - pad.left - pad.right, m.compact)`; `CellSize = UDim2.fromOffset(cellW, cellH)`; `FillDirectionMaxCells = cols` (replaces `cell, cell + 64`).
6. **DecorShopPanel.buildCell** (main-shop art-plate style):
   - Picture well: Frame `PictureWell`, Position `UDim2.fromOffset(CELL_PAD, CELL_PAD)`, Size `UDim2.new(1, -2*CELL_PAD, share, -CELL_PAD)`, BackgroundColor3 `UiKit.Colors.ListWell`, BorderSizePixel 0, `UiKit.corner(well, UiTheme.CornerRadius.Button)`, `UiKit.setCardKind(well, "well")`. `buildPicture(well, id, 1)`; the Studio fallback `Picture` label goes into the well with Size (1, 1).
   - Price: `PRICE_HEIGHT = 24`; Position (0, LINE_HEIGHT), Size `UDim2.fromOffset(0, PRICE_HEIGHT)`, AutomaticSize X, TextScaled false, TextSize `UiTheme.TextSize.Body`, UIPadding left/right 8, `UiKit.setCardKind(price, "tint", "Header")`.
   - Owned: AnchorPoint (1, 0), Position `UDim2.new(1, 0, 0, LINE_HEIGHT)`, Size `UDim2.new(0.4, 0, 0, PRICE_HEIGHT)`, TextXAlignment Right.
   - `DecorBadge.attach(cell, id, { height = UiTheme.DecorShopGrid.badgeHeight })` (default place at the well bottom). Name, Buy button, Robux tag unchanged.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test.lua | world label layouts are complete (change) | id list adds `Vip`; `Vip.w >= 280`; `Vip.wrap == false` |
| UiTheme_Test.lua | radio tiles fill the window (CM2-LIVEFIX1) (new) | for metrics(1920,1080) and metrics(666,295) (assert `.compact` false / true): list of `dialogLayout(m, Dialogs.Radio)`; `cols*cellW + (cols-1)*gap <= list.w` and `> list.w - cols - 1`; same for rows/height; desktop cols 5, iconPx >= 64; phone cols 3, cellH >= 44, iconPx >= 32; `iconPieces("radiojolly")` = `"art_radio_jolly", "icon_music"`; `iconPieces("radioheader")` = `"art_radio_header", "icon_music"` |
| UiTheme_Test.lua | decor shop tile and grid (change) | keep existing column asserts; desktop 1920×1080: inner = list.w − clipPadding(6) sides → `decorShopCell` cols 3, `3*cellW + 20 <= inner`, `>= inner - 3`, `cellH == cellW + bodyExtra`; phone 666×295: cellW >= compactCell |
| UiTheme_Test.lua | decor badge fits under the Limited pill (change) | picture = `(cell + bodyExtra) * pictureShare`, badge height `grid.badgeHeight`; add body fit `(cell + bodyExtra) * (1 - pictureShare) - 6 >= 86` (name 18 + price 24 + button 44) for cell and compactCell |

## Playtest (Studio, via playtester)
Smoke run plus, on desktop 1920×1080 and phone 666×374 (Device Simulator):
1. LF1-1 VIP: `vipSpawn {userId, paid = false}` → `VipBadge` BillboardGui over the VIP head, Size 300×34, `Text.TextScaled == true`, `Text.TextFits == true`; screenshot shows the whole text.
2. LF1-2 Radio: `useradio` → `RadioPanel` visible; `Controls` has a UIGridLayout; desktop: 5 tiles in one row, each tile AbsoluteSize.Y >= 0.9 × Controls.AbsoluteSize.Y, each has a `Badge`; phone: 3+2 tiles, all ≥ 44 px high, Close visible and not overlapping; `radiopick 1` → Choice1 selected; reopen 3× → still one `Badge` per tile.
3. LF1-3 Decor shop: click `DecorButton` → desktop: 3 columns, right edge of the last cell within 12 px of the Grid's right clip inset (no empty strip), `PictureWell` with picture, price pill, chip 34 px high and clear of the Robux tag; phone: 1 column filling the width, Buy tappable, scrolling works.
4. LF1-4 Decor crate: open the crate panel → grid fills the width, cells unchanged otherwise.

## Acceptance
- Checks: `lune run tools/check.luau` all green; expected test count = branch-point baseline + 1 (one new test), all passing.
- (a) VIP text fits the bar on desktop and phone; (b) radio tiles fill the window, Batch 21 keys wired with fallback to today's glyphs; (c) decor shop fills the width (3 columns PC, usable phone), larger pictures in the well plate, prominent price and chip.
- No change to Localization, schema, remotes, ART_NAMES or UiAssets.

## Out of scope
Cutting/uploading Batch 21 (separate step: `cut_raw.py`, ART_NAMES +6, count test); new pictures; VIP top banner; the main shop.
