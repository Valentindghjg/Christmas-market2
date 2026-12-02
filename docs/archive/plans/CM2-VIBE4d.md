# CM2-VIBE4d — Festive windows (wood frame, snow cap, garland, plaque, close) and image icons

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed/committed by: `reviewer`. Part 4 of 7 of CM2-VIBE4; needs VIBE4c. Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`. Replaces the old 4d (placement logic now in 4f) and takes the header and button icons of the old 4e.
Rule: everything below is decided; if something is missing, the implementer stops and reports.

## Goal
Every window built with `UiKit.window` (Lot Manager, Shop, Quests, Advent, Event, Music, Saves and delete confirm, My team, Find players, plot picker, stocking and break-area bars) gets the Figma chrome: wood frame, blurred shadow, snow cap along the top, garland under it, the title as a dark wood plaque with icon, and a cranberry Close with an X. Buttons and labels can carry tinted image icons. Without images everything stays flat and complete.

## Source of truth
Owner chat 2026-11-28 ("every open window like a window with snow on the top", garlands); `assets/ui/src/ui_v2_spec.md` "Festive window". Deviations (layout must not move, see VIBE4 constraints): the plaque stays inside the header row (left, hugging its text) instead of straddling the top edge, because on 1024×710 and on phones a straddling plaque would cover the HUD; the snow cap does not overhang sideways (rail clearance 8 px); the Close keeps its text plus the X icon.

## Implementer tier
Tier: M. Reason: chrome geometry bound to padding and size changes, icon state with accent and badges, and call sites in 12 files.

## Skill checks
- gui: chrome never changes a layout box; the frame reaches at most `outset` px outside the window; new test keeps the desktop Lot Manager chrome clear of the HUD.
- gui: phone: decorations scale by `Skin.compactDecor` (0.5); garland hidden when the window is narrower than 320 px.
- gui: all chrome `Active = false`, `Interactable = false`, ZIndex below content (`z.frame`, `z.decor`); taps reach Close and title-row buttons.
- gui: icons never replace text; an icon that is not ready is hidden and adds no padding.
- gui: selected = accent icon plus the existing outline/fill (not colour alone).
- localization: new keys en/de only where listed.

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | `Festive`, `Icon`, `festiveOutset`, `TabDef.icon` |
| src/client/UiKit.lua | Change | `festive`, window/shadow images, `headerBand`, `setIcon`, `setIconAccent`, `iconBadge`, `snowCap` |
| src/client/{AdventPanel, EventShopPanel, LotManager, Music.client, PlotPicker, QuestPanel, SavePicker.client, ShopPanel.client, TeamPanel.client, TeammateFinder.client}.lua | Change | header icons, close kind, button icons |
| tests/studio/Cases/UiTheme_Test.lua | Change | |

## Data and config (PROVISIONAL)
- `UiTheme.Festive = { outset = 8, outsetCompact = 4, ring = 12, shadowSpread = 24, shadowDrop = 6, snowHeight = 24, garlandHeight = 20, garlandMinWidth = 320, plaquePad = 14, tileSnow = { 120, 32 }, tileGarland = { 200, 34 } }`; on compact screens every px value except `outsetCompact` × `Skin.compactDecor`.
- `function UiTheme.festiveOutset(m: Metrics): number` → `outsetCompact` if compact else `outset`.
- `UiTheme.Icon = { left = 20, leftCompact = 16, top = 18, pad = 10, padCompact = 8, gap = 8, gapCompact = 6, badgePad = 6 }`.
- `TabDef.icon` and `UiTheme.LotManagerTabs` icons: Supplier supplier, Catalog tree, Pricing pricing, Employees employees, Land land, Analytics analytics.
- Icon names are the manifest keys without `icon_` (e.g. `lotmanager`, `findplayers`, `returnbay`).

## Steps
1. `UiKit.festive(frame: GuiObject, opts: { garland: boolean?, snow: boolean?, outset: number?, outsetBottom: number? })` (defaults true; outsets default `festiveOutset`; `cover` takes the bottom outset separately), applied when ready (`UiSkins.onReady`), re-applied on size/padding changes. With `k = compactDecor` when the frame's ScreenGui is compact (attribute `KitCompact`, set by `onLayout`), else 1; `o = festiveOutset`:
   - `FrameSkin` ImageLabel `window_frame`, Slice, `SliceScale = Skin.sliceScale × k`, `cover(frame, skin, o)`, ZIndex `z.frame`; frame `BackgroundTransparency = 1`, `Outline` stroke Transparency 1, `Shade` off (same restore rules as `UiKit.skin`).
   - `SnowCap` Frame (transparent) at the cover box top (`-padL - o`, `-padT - o`), width cover width, height `snowHeight·k`, ZIndex `z.decor`; children `SnowLeft` (`snow_end_left`, square side = height, x 0), `SnowRight` (`snow_end_right`, anchored right), `SnowMid` (`snow_tile`, `ScaleType = Tile`, `TileSize = UDim2.fromOffset(120·h/32, h)`, between the ends).
   - `Garland` ImageLabel `garland_tile`, Tile, `TileSize = (200·g/34, g)` with `g = garlandHeight·k`; x from `ring·k − o − padL` to the same inset on the right, y `ring·k − o − padT − 2`; ZIndex `z.decor`; hidden when the frame is narrower than `garlandMinWidth`.
2. `UiKit.window(frame, options)`: calls `festive(frame, { garland = options.garland ~= false })`. The shadow sibling, when ready: background transparent (`shown` = 1) and a child ImageLabel `ShadowSkin` (`window_shadow`, Slice), covering the shadow expanded by `shadowSpread·k` on each side, `shadowDrop·k` lower; it follows the shadow's `Visible`.
3. `UiKit.headerBand(title: TextLabel, iconName: string?)`: when ready, `UiKit.skin(title, "plaque")`, then resize the `Skin` to hug the text: width `min(title box width, KitText.TextBounds.X + 2·plaquePad + icon space)`, left-aligned, full height; `KitText.TextColor3 = PlaqueText`, `TextOutline` stroke `PlaqueStroke`, Thickness `Skin.plaqueOutline` (attribute `KitTextOutline`); `HeaderRule` hidden; `HeaderInset.PaddingLeft = plaquePad` (+ icon). With `iconName`: `setIcon(title, iconName, "left")`, icon colour PlaqueText. Not ready: VIBE4a band, icon only if its image is ready.
4. Icons:
   - `UiKit.setIcon(target: TextLabel | TextButton, name: string, placement: "left" | "top", compact: boolean?, badge: string?)`: idempotent (replaces child `Icon`). ImageLabel `Icon` (`icon_<name>`, Fit, ZIndex `z.icon`, Active/Interactable false). Padding goes on the target's first UIPadding, else a new `IconInset`. Sizes as `UiTheme.Icon` (left: `PaddingLeft = pad + size + gap`, icon at `-(size + gap)`, `TextXAlignment = Left`; top: `PaddingTop = size + 6`, icon centred above). With `badge` (a colour name) the icon sits in a child `IconBadge` (`badge_round_white` tinted `colors[badge]`, side `size + badgePad`; fallback a round Frame in that colour) and the icon shrinks to `size − 4`.
   - Colour: `colors.Gold` when attribute `IconAccent`, else `target.TextColor3` (re-tinted on change); with a badge the icon is `colors.Cream`.
   - `UiKit.setIconAccent(target, on: boolean)`: sets `IconAccent`; with a badge it swaps the badge between `Header` (on) and `Sand` (off) and the icon between Cream (on) and Gold (off).
   - Image not ready: no `Icon`, no padding change; `onReady` applies it.
   - `UiKit.iconBadge(parent: GuiObject, name: string, px: number, fill: string, iconColor: string?): Frame` → Frame `Badge` px×px: child `Back` (round fallback Frame in `colors[fill]`, skin `badge_round_white` tinted) and `Icon` (`px − 10`, `colors[iconColor or "Cream"]`); the caller positions it.
   - `UiKit.snowCap(target: GuiObject, height: number)`: the `SnowCap` of step 1 for a single control, inside its top edge (y 0, no outset, so a clipping rail never cuts it).
5. Close buttons: `UiKit.setButtonKind(button, "close")` and `setIcon(button, "close", "left")` for LotManager `CloseLotManager`; Advent, Event, Music, Quests `CloseButton`; Shop, TeamPanel, TeammateFinder `Close`.
6. Header icons at the `headerBand` call: LotManager lotmanager; Shop shop; Quests quests; Advent calendar; Event event; Music music; SavePicker Title saves, confirmTitle close; TeamPanel team; TeammateFinder findplayers; PlotPicker land.
7. Button icons (`setIcon(…, "left")`): SavePicker BackToGame chevronleft, ConfirmDelete close, row Play place; PlotPicker Choose and Yes place, No close; QuestPanel DailyClaimButton gift, quest-row ClaimButton place. Glyph buttons (PlotPicker ◀ ▶, Music − +) unchanged.
8. Lot Manager tabs: `setIcon(tab, tab.icon, "left", m.compact, "Sand")` (re-run when `m.compact` changes, attribute `IconCompact`); `updateTabs` calls `setIconAccent(tab, selected)`.
9. `UiKit.listStatus`: `TextColor3 = colors.Muted`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | festive chrome clears the HUD (new) | every non-compact MATRIX size: `hudLayout(m).manager` grown by `festiveOutset(m)` on all sides does not `overlaps` `hud` |
| UiTheme_Test | festive outsets fit the window padding (new) | `outsetCompact + ring·0.5 <= 10` (ring ≤ 2 px into the 6 px phone padding); desktop `ring - outset <= 6` |
| UiTheme_Test | Lot Manager tabs have icons (new) | each `LotManagerTabs[i].icon` is a key of `UiAssets.Pieces` after prefix `icon_` |
| UiTheme_Test | icon sizes fit a 44 px control (new) | `top + 6 + 16 <= 44`; `pad + left + gap <= 40` |

## Playtest (Studio; queued for CM2-RC5)
1. Open each rail window and the stocking bar: frame has `FrameSkin`, `SnowCap`, `Garland` (stocking: garland visible; phone 667×317: garland hidden on the bar if < 320 px); `probe ""` → 0 problems each.
2. Shop `Close`: `KitKind = "close"`, child `Icon`; press closes the window.
3. Lot Manager: press `Tab_Pricing` → its `IconBadge` tint Header, `Tab_Supplier`'s Sand.
4. Tutorial (fresh save, `resetTutorial`): arrow targets `LotManagerButton`, `Tab_Supplier`, `AddRecommended`/`OrderTrees` (names unchanged).

## Acceptance
- Standard checks; headless = previous + 4; `ui_scan` 0; `rojo build`.
- Phone baselines unchanged; no server, remote or save change; flat fallback with ids 0.

## Out of scope
HUD (e), bars' controls (f), tab pages and rows (g).

## Amendment 2026-11-28 (owner: plaque across the top edge and Close on the corner, as in Figma)
Overrides the plaque/Close deviation in "Source of truth" and steps 3 and 5 on **non-compact** screens. Compact keeps steps 3 and 5 as written (fallback).
- Config: `Festive.plaqueHeight = 44`, `plaqueOverhang = 22`, `plaqueMaxWidth = 360`, `closeSize = 44`, `closeOut = 8`. Localization `closeGlyph` = "X" (en, de).
- Layout (desktop only, phone baselines unchanged): `hudLayout` manager `top += plaqueOverhang` (height shrinks to fit). `dialogLayout` non-compact: `frame.y = max(centred y, m.margin + HUD_HEIGHT + GAP + plaqueOverhang)` (= 116), `frame.h = min(frame.h, m.height − m.margin − frame.y)`. Update only desktop expectations that change by exactly this rule.
- `UiKit.headerBand(title, iconName?, straddle: ("center" | "left")?)`: with `straddle`, not compact and the plaque image ready, it builds a Frame `TitlePlaque` as a child of the title's parent window: skin `plaque`, height `plaqueHeight`, width `min(TextBounds.X + 2·plaquePad + icon space, plaqueMaxWidth, frame.w − 2·(closeSize + 16))`, centre y on the frame's top edge (`y = −padT − plaqueHeight/2`); x centred (center) or 16 px from the frame's left edge (left). Its child `PlaqueText` mirrors `Title.Text` (PlaqueText colour, `TextOutline` PlaqueStroke 2.5, `KitTextOutline`); the icon sits in it. `Title.TextTransparency = 1`, `HeaderRule` hidden; Title keeps its name, box and text (hooks unchanged). On compact, or with the image not ready, `TitlePlaque` is hidden and step 3 applies.
- Calls: every window `headerBand` call in step 6 passes `"center"`; StockingMode and BreakAreaMode (VIBE4f) pass `"left"`; SavePicker `confirmTitle` passes nothing (in-row).
- Close on the corner (step 5 buttons, not compact): 44×44 square at `x = frame.w − padL − closeSize + closeOut`, `y = −padT − closeOut` (8 px outside the frame's top-right); `Text = localized("closeGlyph")`; when its `close` icon is ready the icon is centred and `KitText.TextTransparency = 1`. On compact the Close keeps its layout box and text (step 5).
- Tests (headless, +2): "plaque clears the HUD": every non-compact MATRIX size, for `hudLayout(m).manager` and every `UiTheme.Dialogs` spec, the box (frame centre x ± 180, frame.y − 22, 44 high) does not overlap `hud`; "corner close stays on screen": the Close square of the manager and every dialog lies inside the screen.
- Playtest add: Lot Manager on desktop → `TitlePlaque` visible, its top above `Frame` top, `probe ""` 0; Close square at the corner closes it.
