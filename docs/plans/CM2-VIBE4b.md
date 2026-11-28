# CM2-VIBE4b — Own line icon set, drawn in code

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed and committed by: `reviewer`. Part 2 of 5 of CM2-VIBE4; depends on CM2-VIBE4a. Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A consistent monochrome line icon set (24 grid, 2 px rounded strokes) that the kit draws from Frames at runtime, so there are no image uploads, no asset IDs, no moderation wait and no blank box. PNG previews of the same geometry go to `assets/ui/` for review. This part ships the kit only; parts c–e place the icons.

## Source of truth
Backlog CM2-VIBE4 Accept (b), (c); DECISION_LOG 2026-11-28 "full UI redesign in cream/beige" ("drawn by us in code or as hand-built vector PNGs"; no Figma, Firefly or AI service). Method decision (engineering): runtime Frames, because uploads need the Open Cloud key (`ROBLOX_OPEN_CLOUD_API_KEY`, `tools/art/art.luau`), a Decal → Image ID step and moderation, and every image would still need a fallback. With no image there is nothing to fall back from: the icon always sits next to its button text, and an unknown icon name simply draws nothing. `ui_scan` stays 0 because there is no `rbxassetid`.

## Implementer tier
Tier: M. Reason: new shared geometry module, a Frame renderer with rotation math, an export tool and a Python preview renderer.

## Skill checks
- gui: icons never replace text; every icon button keeps its localized label (text fallback by design).
- gui: icon parts are `Active = false`, `Interactable = false`, so taps still reach the button.
- gui: icon parts stay inside their button; Border strokes are inset so `probe` stroke checks stay 0.
- luau: `UiIcons` is pure data plus functions (no Instances, no `game`), so Lune and Studio both require it.
- tooling: the export and preview scripts are reproducible and offline; PNGs are generated, never hand-edited.

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiIcons.lua | New | geometry, `Names`, `get` |
| src/shared/UiTheme.lua | Change | `UiTheme.Icon` sizes |
| src/client/UiKit.lua | Change | `icon`, `setIcon`, `setIconAccent` |
| tests/headless/run.luau | Change | register `UiIcons = "src/shared/UiIcons.lua"` |
| tests/studio/Cases/UiIcons_Test.lua | New | geometry rules |
| tools/ui/export_icons.luau | New | writes `assets/ui/icons.json` |
| tools/ui/render_icons.py | New | writes PNG previews |
| assets/ui/README.md, assets/ui/icons.json, assets/ui/icons/*.png, assets/ui/icons_sheet.png | New | provenance, generated previews |

## Data and config
Primitive kinds on the 24 grid: `L x1 y1 x2 y2` line; `P x1 y1 x2 y2 …` closed polyline; `R cx cy r` ring; `D cx cy r` dot; `B x y w h r` outlined rounded box; `F x y w h r` filled rounded box. In Luau each primitive is an array, e.g. `{ "B", 5, 4, 14, 17, 2 }`.

| Name | Primitives |
|---|---|
| lotManager | B 5 4 14 17 2; F 9 2 6 4 1; L 8 10 16 10; L 8 14 16 14; L 8 18 13 18 |
| shop | B 4 9 16 12 2; L 9 9 9 4; L 15 9 15 4; L 9 4 15 4 |
| quests | B 4 3 16 18 2; L 8 9 10 11; L 10 11 15 7; L 8 16 16 16 |
| saves | B 3 7 18 13 2; F 3 5 8 4 1 |
| team | R 9 8 3; R 16 9 3; B 4 13 10 8 3; B 13 14 8 7 3 |
| finder | R 10 10 6; L 15 15 20 20 |
| music | D 8 18 3; D 16 16 3; L 11 18 11 6; L 19 16 19 4; L 11 6 19 4 |
| showHud | B 2 7 20 10 5; D 12 12 3 |
| hideHud | B 2 7 20 10 5; D 12 12 3; L 4 20 20 4 |
| cash | B 2 6 20 12 2; R 12 12 3; D 6 12 1; D 18 12 1 |
| reputation | P 12 3.5 14.4 9.3 20.6 9.7 15.8 13.7 17.3 19.8 12 16.5 6.7 19.8 8.2 13.7 3.4 9.7 9.6 9.3 |
| day | R 12 12 9; L 12 12 12 7; L 12 12 16 14 |
| close | L 6 6 18 18; L 18 6 6 18 |
| rotate | R 12 13 7; L 12 6 15 3; L 12 6 15 9 |
| row | D 6 12 3; D 12 12 3; D 18 12 3; L 3 18 21 18 |
| check | L 5 12 10 17; L 10 17 19 7 |
| putBack | B 4 13 16 8 2; L 12 3 12 11; L 12 11 9 8; L 12 11 15 8 |
| place | L 12 3 12 15; L 12 15 8 11; L 12 15 16 11; L 4 20 20 20 |
| plus | L 12 5 12 19; L 5 12 19 12 |
| minus | L 5 12 19 12 |
| supplier | B 2 6 12 11 1; B 14 9 7 8 1; D 7 19 2; D 17 19 2 |
| catalog | B 3 3 8 8 2; B 13 3 8 8 2; B 3 13 8 8 2; B 13 13 8 8 2 |
| pricing | B 3 6 18 12 3; D 7 12 1.5; L 11 10 17 10; L 11 14 15 14 |
| employees | R 12 8 4; B 5 14 14 7 3 |
| land | L 7 3 7 21; B 7 4 11 7 1; L 3 21 21 21 |
| analytics | L 6 19 6 13; L 12 19 12 6; L 18 19 18 10; L 3 21 21 21 |
| advent | B 3 5 18 16 2; L 3 10 21 10; L 8 3 8 7; L 16 3 16 7; D 12 15 1.5 |
| event | L 12 3 12 21; L 4.2 7.5 19.8 16.5; L 4.2 16.5 19.8 7.5 |
| gift | B 3 10 18 11 2; L 12 10 12 21; R 9 6 3; R 15 6 3 |
| chevronLeft | L 15 5 8 12; L 8 12 15 19 |
| chevronRight | L 9 5 16 12; L 16 12 9 19 |
| trash | B 6 8 12 13 2; L 4 7 20 7; L 10 4 14 4 |
| play | P 8 5 19 12 8 19 |

`UiTheme.Icon = { left = 20, leftCompact = 16, top = 18, pad = 10, padCompact = 8, gap = 8, gapCompact = 6, stroke = 2 }` (PROVISIONAL).

## Steps
1. `UiIcons.lua` (`--!strict`):
   - `UiIcons.Shapes` holds the table above. `UiIcons.Names` lists the names in table order.
   - `function UiIcons.get(name: string): { { any } }?` returns the shapes or nil.
2. `UiKit.icon(parent: Instance, name: string, px: number): Frame?`:
   - Unknown name: `warn` once per name and return nil.
   - Else a Frame `Icon` px×px, transparent, `Active = false`, `Interactable = false`, attribute `IconName`. With k = px/24 and s = `UiTheme.Icon.stroke`, every part is a child Frame with BorderSizePixel 0, `Active = false`, `Interactable = false`, and attribute `IconPart` = "fill" or "stroke":
   - L, and each segment of P (closing back to the first point): AnchorPoint 0.5,0.5; Position = the midpoint × k; Size (length·k + s, s); `Rotation = math.deg(math.atan2(dy, dx))`; UICorner `UDim.new(0.5, 0)`; filled.
   - R: Position ((cx−r)·k + s, (cy−r)·k + s); Size (2r·k − 2s) both ways; transparent; UICorner 0.5 scale; UIStroke `Stroke` (Border, Thickness s). Insetting by s keeps the outer edge on the geometry.
   - B: as R with the box (x·k + s, y·k + s, w·k − 2s, h·k − 2s) and UICorner offset `math.max(0, r·k − s)`.
   - D: filled, Position ((cx−r)·k, (cy−r)·k), Size 2r·k, UICorner 0.5 scale. F: filled box with UICorner offset r·k.
3. `UiKit.setIcon(button: TextLabel | TextButton, name: string, placement: "left" | "top", compact: boolean?)` (labels too: the HUD chips use it). It is idempotent: it destroys an existing child `Icon` first.
   - Reuse the button's first UIPadding, or create `IconInset`.
   - left: size = `left` or `leftCompact`, pad, gap (compact variants when `compact == true`); `PaddingLeft = pad + size + gap`; icon AnchorPoint (0, 0.5), Position `UDim2.new(0, -(size + gap), 0.5, 0)`; `TextXAlignment = Left`.
   - top: size `top`; `PaddingTop = size + 6`; icon AnchorPoint (0.5, 0), Position `UDim2.new(0.5, 0, 0, -(size + 2))`.
   - Colour: `colors.Gold` when the attribute `IconAccent` is true, else `button.TextColor3`; recoloured on `TextColor3` changes (one connection per button, kept in a weak table). Stroke parts set `UIStroke.Color`, fill parts `BackgroundColor3`. So disabled (Muted text) and Primary (Cream text) icons follow automatically.
   - `UiKit.setIconAccent(button: TextLabel | TextButton, on: boolean)` sets the attribute and recolours.
4. `tools/ui/export_icons.luau`: `require("../../src/shared/UiIcons")`. It writes `assets/ui/icons.json` = `{ grid = 24, stroke = 2, names = Names, icons = Shapes }` (serde json, pretty).
5. `tools/ui/render_icons.py` (PIL only, run `python tools/ui/render_icons.py`):
   - Read the JSON; scale 4 (96 px), stroke 8, colour #3A2E24 on transparent.
   - L/P: `line` plus round caps (an ellipse of radius 4 at each end).
   - R: `ellipse(outline, width=8)`. D: filled ellipse. B: `rounded_rectangle(width=8, radius=r·4)`. F: filled rounded rectangle.
   - Write `assets/ui/icons/<name>.png`, then `assets/ui/icons_sheet.png` (8 columns of 112 px cells on #F6EFE3, name below in PIL's default font).
6. `assets/ui/README.md` provenance:
   - Original line icons drawn by the CM2 engineering agents on 2026-11-28 as primitives in `src/shared/UiIcons.lua`; no third-party, reference-game or AI-generated art.
   - The game draws them from Frames; the PNGs are generated previews and are never uploaded.
   - Regenerate: `lune run tools/ui/export_icons.luau` then `python tools/ui/render_icons.py`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiIcons_Test | names match shapes | `Names` unique, each has shapes, count 33 |
| UiIcons_Test | primitive arity | L 4, R 3, D 3, B 5, F 5, P even ≥ 6 numbers |
| UiIcons_Test | geometry stays on the grid | every point, ring/dot extent and box edge in [2, 22]; R r ≥ 3; D r ≥ 1; B/F w,h ≥ 6 (F ≥ 4), r ≤ min(w,h)/2 |
| UiIcons_Test | the names parts c–e use exist | every name in the table above via `get` |
| UiIcons_Test | icon sizes fit a 44 px control | `top + 6 + 16 <= 44`; `pad + left + gap <= 40` |

## Playtest (Studio, via playtester)
Queued for CM2-RC5 with part c (icons first appear there).

## Acceptance
- Standard checks; headless 861/861 (856 + 5); `ui_scan` 0; `rojo build`.
- `assets/ui/icons_sheet.png` shows all 33 icons legibly (the reviewer looks at the sheet).
- No `rbxassetid`, no upload, no change outside the files above.

## Out of scope
Placing icons (c–e); image uploads (dropped, see Source of truth).
