# CM2-VIBE4c — v2 tokens, FredokaOne and the skin kit (chunky buttons, cards, fallback)

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed/committed by: `reviewer`. Part 3 of 7 of CM2-VIBE4; needs VIBE4b. Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`. Replaces the old 4c (HUD logic now in 4e).
Rule: everything below is decided; if something is missing, the implementer stops and reports.

## Goal
Kit buttons and cards show the Figma 9-slice skins (chunky lip, pressed image, text 2 px down on press, outlined white text on caramel/cranberry), FredokaOne and the v2 palette. Until an image loads (or if it fails, or `UiAssets.Enabled` is false) the control keeps the flat code look: never blank.

## Source of truth
Owner chat 2026-11-28 (v2, "exactly from Figma"); `assets/ui/src/ui_v2_spec.md` (Palette, Type, Chunky button). Supersedes VIBE4a palette, fonts, radii; its hover/press logic stays.

## Implementer tier
Tier: M. Reason: image loader plus a text proxy and skin state kept in sync across fill, hover, press, disabled, selected; no saves, money or remotes.

## Skill checks
- gui: skins lie inside the box (no layout/baseline change); tap targets ≥ 44 px; `probe` 0.
- gui: fallback first: complete without its image; the skin appears only after `PreloadAsync` Success.
- gui: states are not colour alone: pressed = pressed image + 2 px text shift; selected = active skin + kept 2 px outline value; disabled = disabled image + Muted text.
- input: hover/press only via the existing `InputBegan/Ended` path; decorations `Active`/`Interactable` false.
- localization: no new strings; the proxy copies `AutoLocalize`.
- luau: `--!strict`; `ui_scan` 0 (no literal colours, fonts, sizes, `rbxassetid` in `src/client`).

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | palette, fonts, radii, `Skin` |
| src/shared/UiStyle.lua | Change | skin rules |
| src/client/UiSkins.lua | New | preload and ready state |
| src/client/UiKit.lua | Change | skins, proxy, probe, hook |
| tests/studio/Cases/UiStyle_Test.lua, UiTheme_Test.lua | Change | |

## Data and config
`UiTheme.Colors` (RGB, PROVISIONAL, Figma palette; "(new)" = added key):

| Key | RGB | Key | RGB |
|---|---|---|---|
| Panel | 255,248,236 | Gold | 142,85,25 |
| Cream, Toast, Row | 255,251,244 | GoldText | 107,63,20 |
| ListWell, SandHover | 234,217,188 | Header | 178,113,38 |
| Sand | 244,230,204 | Primary | 200,131,47 |
| Selected | 255,235,200 | Red | 178,58,50 |
| Disabled | 240,228,206 | Valid | 95,138,90 |
| DarkText, Shadow | 58,42,28 | Brick (new) | 168,85,63 |
| Muted | 107,88,69 | Wood (new) | 154,106,64 |
| Placeholder | 150,130,108 | WoodDark (new) | 110,70,38 |
| Outline | 205,181,140 | PlaqueText (new) | 255,243,223 |
| TextStroke (new) | 107,63,20 | PlaqueStroke (new) | 78,46,21 |
| Pine (new) | 63,107,78 | PineTint (new) | 220,235,221 |
| Snow (new) | 255,255,255 | | |

- Fonts: `UiTheme.Fonts = { Title = { family = FREDOKA, weight = "Regular" }, Body = { family = FREDOKA, weight = "Regular" }, Light = { family = BUILDER, weight = "SemiBold" } }` with locals `FREDOKA = "rbxasset://fonts/families/FredokaOne.json"`, `BUILDER = "rbxasset://fonts/families/BuilderSans.json"`; `fontFace(role)` = `Font.new(Fonts[role].family, Enum.FontWeight[Fonts[role].weight])`.
- `CornerRadius = { Button = 12, Row = 12, Panel = 14 }`. Strokes, Motion, ClipInset unchanged (still 8).
- `UiTheme.Skin = { sliceScale = 0.25, compactDecor = 0.5, lip = 4, pressShift = 2, hoverTint = { 244, 244, 244 }, textOutline = 1.5, plaqueOutline = 2.5, z = { frame = -2, decor = -1, skin = 0, text = 1, icon = 2 } }` (PROVISIONAL)

## Steps
1. UiTheme: values above (comment "CM2-VIBE4c").
2. UiStyle (pure):
   - `LightTextFills = { Primary, Header, Red, Valid }`; `UiStyle.outlined(fill: string): boolean` = same set (white text gets `TextOutline`).
   - `UiStyle.buttonSkin(fill: string?, state: { selected: boolean, disabled: boolean, pressed: boolean, kind: string? }): string?`, first rule wins: disabled → `btn_disabled`; `kind` "close" → `btn_close`, "card" → `card_lip`; selected → `card_lip_active`; fill Primary or Header → `btn_primary` (`_pressed` when pressed); Red → `btn_close`; Valid → `badge_white` (tinted Valid by the kit); Sand, SandHover, Panel, Row, Cream, Selected → `btn_secondary` (`_pressed` when pressed); else nil.
   - `UiStyle.pieceLip(piece: string): number` → `Skin.lip` for `btn_*`, `card_*`, `pill_lip`; else 0.
3. `UiSkins.lua` (client): `start()` once (guard), in `task.spawn`: list `UiAssets.content(name)` of every piece; `ContentProvider:PreloadAsync(list, callback)`; the callback marks `ready[name] = (status == Enum.AssetFetchStatus.Success)`; afterwards `done = true` and fire the listeners. API: `ready(name): boolean`, `content(name): string?` (only when ready), `onReady(fn: () -> ())` (calls at once when done), `report(): { done: boolean, ready: number, failed: { string } }`. UiKit calls `start()` at require.
4. UiKit `UiKit.skin(target: GuiObject, piece: string?, tint: Color3?)`:
   - Records `{ piece, tint }` (weak table); applies now if ready, else on `onReady`.
   - Apply (ready): child ImageLabel `Skin`: `Image = content`, `ScaleType = Slice`, `SliceCenter = Rect.new(slice…)`, `SliceScale = min(Skin.sliceScale × (compactDecor if attribute `KitCompact`), H / (y0 + pixH − y1), W / (x0 + pixW − x1))` (small targets never squash; recomputed on `AbsoluteSize` change), `ImageColor3 = tint or white`, transparent, `ZIndex = z.skin`, Active/Interactable false; covers the box via `cover(target, skin, 0)`.
   - Also: target `BackgroundTransparency = 1` (original stored once in attribute `KitBgT`); `Outline` stroke `Transparency = 1`; `Shade` gradient `Enabled = false`. For TextLabel/TextButton targets install the proxy (step 5).
   - `piece == nil` or not ready: remove `Skin` and proxy, restore `KitBgT`, stroke `Transparency = Style.StrokeTransparency`, Shade on, target `TextTransparency = 0`.
   - `cover(target, child, outset)` (local): reads the target's first UIPadding (0 if none); `Position = UDim2.fromOffset(-padL - outset, -padT - outset)`, `Size = UDim2.new(1, padL + padR + 2·outset, 1, padT + padB + 2·outset)`; re-runs on padding property changes.
5. Text proxy (local `ensureProxy(target, lip)`):
   - Child TextLabel `KitText`, `ZIndex = z.text`, transparent, Active/Interactable false, same `AutoLocalize`; covers the box minus `lip` at the bottom (`cover` then `Size.Y.Offset -= lip`).
   - Mirrors on change: Text, TextColor3, FontFace, TextSize, TextScaled, TextWrapped, TextXAlignment, TextYAlignment, TextTruncate, RichText; clones `UITextSizeConstraint` children (now and on `ChildAdded`). Target `TextTransparency = 1` while the proxy exists.
   - When `UiStyle.outlined(fill)`: proxy UIStroke `TextOutline` (Contextual, `colors.TextStroke`, Thickness `Skin.textOutline`, attribute `KitTextOutline = true`).
6. Buttons:
   - `UiKit.button` calls `refreshButtonSkin(value)` after `decorate`.
   - Local `refreshButtonSkin(button)` = `UiKit.skin(button, UiStyle.buttonSkin(fillName(hoverBase[button] or button.BackgroundColor3), { selected = KitSelected attr, disabled = KitDisabled attr, pressed = pressed[button], kind = KitKind attr }), tint)`, with tint `colors.Valid` for `badge_white`. Proxy lip = `pieceLip(piece)`.
   - `setFill`, `setEnabled` and `setSelected` (sets attribute `KitSelected`) call it. `UiKit.setButtonKind(button, kind: string?)` sets `KitKind` and refreshes.
7. Interaction on skinned buttons (inside `applyInteraction`): hover → `Skin.ImageColor3 = hoverTint` (Valid tint unchanged); idle/release → back; press/touchPress → `pressed[button] = true`, refresh, proxy `Position.Y.Offset += pressShift`; release/idle → false and shift back. UIScale motion unchanged.
8. Cards: `UiKit.card(frame)` also calls `UiKit.skin(frame, "card_lip")`. New `UiKit.setCardKind(frame, kind: "card" | "cardActive" | "cardSand" | "well" | "pill" | "tint" | "none", tint: string?)` → `card_lip`, `card_lip_active`, `card_sand_lip`, `well_sand`, `pill_lip`, `badge_white` (tinted `colors[tint]`; text targets get Cream text + `TextOutline`, fallback fill `colors[tint]`), nil.
9. Probe: a Contextual stroke with attribute `KitTextOutline == true` is not reported. Studio hook action `skins` returns `UiSkins.report()`.
10. `animateToast`: when the toast has `KitText`, tween `KitText.TextTransparency` and `Skin.ImageTransparency` instead of the label's own.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiStyle_Test | text colour follows the fill | Cream on Primary, Header, Red, Valid; DarkText on the other fills |
| UiStyle_Test | font roles | Title/Body FredokaOne Regular, Light BuilderSans SemiBold |
| UiStyle_Test | button and tab decorations / card / window / header | radius 12 / 12 / 14 / 12 |
| UiStyle_Test | button skin (new) | step 2 rules incl. pressed, order disabled > close > selected, unknown fill → nil |
| UiStyle_Test | piece lip (new) | btn_primary 4, card_lip 4, pill_lip 4, well_sand 0, window_frame 0 |
| UiTheme_Test | text colour pairs meet WCAG contrast | DarkText ≥ 7 and Muted ≥ 4.5 on Panel, Cream, ListWell, Sand, Selected, Disabled; GoldText ≥ 4.5 on Panel, Selected; Gold ≥ 3 on Panel; drop the Cream-on-Primary/Header pairs |
| UiTheme_Test | outlined light text (new) | for every `UiStyle.outlined` fill: ratio(Cream, fill) ≥ 3 and ratio(Cream, TextStroke) ≥ 7 |

## Playtest (Studio; queued for CM2-RC5)
1. Smoke; hook `skins` → `done = true`, `failed` empty (else list the names).
2. `HudRailUI/Rail/ShopButton` has `Skin` and `KitText`; `interact press` → `btn_secondary_pressed` image, `KitText` 2 px lower; release → back.
3. `probe ""` → 0 problems with the Shop open and with the Lot Manager open.

## Acceptance
- Standard checks; headless = previous + 3; `ui_scan` 0; `rojo build`.
- With every id 0: VIBE4a look in v2 colours, no `Skin` child anywhere.
- No layout, phone baseline, server or remote change.

## Out of scope
Parts d–g.
