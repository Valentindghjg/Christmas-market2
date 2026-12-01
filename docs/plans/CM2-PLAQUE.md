# CM2-PLAQUE — Window titles fit their plaque on desktop

Written by: `planner-high` (Opus 5.5, medium), 2026-12-01. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Every festive window title sits inside its wood plaque and clears the close X, and the UI probe reports a title that does not.

## Source of truth
Backlog entry CM2-PLAQUE (absorbs CM2-KID2a; accept (a)-(e)); Studio readings in `docs/CLAUDE_BACKLOG.md` "Studio-Test ausstehend" (CM2-KID3b line) and `docs/archive/PROGRESS_2026-11-30_to_2026-12-01_SLIM9-KID1-KID2-UI3MOCK.md` (KID2a probe line); festive chrome rules in `src/shared/UiTheme.lua` `UiTheme.Festive` (CM2-VIBE4d, amendment 2026-11-28). No owner decision needed.

## Diagnosis (accept (a), from the code; P0/P2 confirm it in Studio)
Cause: **left-padding creep on `PlaqueText`** in `UiKit.headerBand` (`src/client/UiKit.lua`, straddle branch of `applyBand`, about lines 1641-1676).
1. Every `applyBand` call clears `PlaqueText`'s attribute `IconBaseLeft` and calls `UiKit.setIcon(text, iconName, "left", false)`.
2. `layoutIcon` (about line 1047) then re-reads the base from the *current* `HeaderInset.PaddingLeft`, which already holds `plaquePad + 28` from the last call, and adds `occupied + gap` (20 + 8) again. The flat/hug branch resets its padding before clearing the attribute (line 1682); the straddle branch does not.
3. `refresh` runs on every title `Text`/`AbsoluteSize` change, every host `AbsoluteSize`/`Visible` change (the "Open" UIScale tween changes `AbsoluteSize` each frame), padding changes and `UiSkins.onReady`. So each open adds 28 px per refresh: 42, 70, 98, ... The plaque width stays `textWidth + 2*14 + 28`, so the text and icon slide right out of the wood (or truncate to "…").
4. Why the probe passed: `textFits` returns `true` early when `TextFits` is true and otherwise compares `TextBounds` (the truncated width) to the label box. It never compares where the text is drawn with the plaque. The readings match: 217 = 161 + 2*14 + 28 (the plaque width after one refresh), and KID2a "`PlaqueText fit text 28x20 box 681,95 178x42`" is a title truncated after the padding outgrew the box.
5. Secondary (hardening, same plan): the width has no rounding slack (content exactly `textWidth`), and `PlaqueText` copies `TextSize`/`FontFace` only once, at creation.
If P0 contradicts this (PaddingLeft stays 42 across opens while the title overflows), the playtester reports the readings and the planner amends.

## Implementer tier
Tier: L. Reason: bug whose cause was unknown at filing (template rule); the diagnosis above is from code and is confirmed only in Studio.

## Skill checks
- roblox-gui: size text from `GetTextBoundsAsync` with `FontFace` (already so); leave room for `UIStroke` (the 2.5 px plaque outline sits in the 14 px pad); repeat open/close to test leaks and drift (P2).
- roblox-gui: place by measured `AbsolutePosition`/`AbsoluteSize`; check every element pair that shows together (plaque vs close X).
- roblox-localization: no new player text; probe strings are developer-only, not in `Localization.lua`.
- roblox-luau-core: `if` expressions, no falsy fallbacks on numbers; Luau patterns are not regex.
- Repo: Rojo is the source of truth; no Studio-only edits persist (P0 check).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `Festive.plaqueSlack`; pure `plaqueWidth`, `textExtent`, `plaqueProblem` |
| `src/client/UiKit.lua` | Change | padding reset, width via `plaqueWidth`, TextSize/FontFace sync, hug alignment, probe kind `plaque` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | three test cases |
| `docs/TEST_PLAN.md` | Change | one sentence in J (see step 6) |

## Data and config
`UiTheme.Festive.plaqueSlack = 2` (PROVISIONAL; px of rounding room for the title text in a plaque). Comment: `-- CM2-PLAQUE: px of rounding room so a measured title never truncates in its plaque.` No schema, remote or save change.

## Steps
1. **`UiTheme.plaqueWidth(textWidth: number, iconSpace: number, hostWidth: number): number`** (next to `UiTheme.contains`). With `F = UiTheme.Festive`:
   `w = math.ceil(textWidth) + 2 * F.plaquePad + iconSpace + F.plaqueSlack`; `w = math.min(w, F.plaqueMaxWidth)`; if `hostWidth > 0` then `w = math.min(w, hostWidth - 2 * (F.closeSize + 16))`; return `math.max(w, 0)`. Comment: `-- CM2-PLAQUE: width of a straddling title plaque (text, pads, icon, slack; clear of the close X).`
2. **`UiTheme.textExtent(box: Box, pad: { left: number, right: number, top: number, bottom: number }, boundsW: number, boundsH: number, alignX: string, alignY: string): Box`**. Content `cx = box.x + pad.left`, `cw = box.w - pad.left - pad.right` (same for y/h with top/bottom). x: `"Left"` → `cx`; `"Right"` → `cx + cw - boundsW`; else (`"Center"`) → `cx + (cw - boundsW) / 2`. y: `"Top"` → `cy`; `"Bottom"` → `cy + ch - boundsH`; else → `cy + (ch - boundsH) / 2`. Returns `{ x, y, w = boundsW, h = boundsH }`. Comment: `-- CM2-PLAQUE: where a label draws its text (TextBounds placed by alignment inside the padded box).`
3. **`UiTheme.plaqueProblem(plaque: Box, text: Box, icon: Box?, truncated: boolean, close: Box?): string?`**. Order: `truncated` → `"trunc"`; `not UiTheme.contains(plaque, text, 1)` → `"text"`; `icon and not UiTheme.contains(plaque, icon, 1)` → `"icon"`; `close and UiTheme.overlaps(plaque, close)` → `"close"`; else `nil`. Comment: `-- CM2-PLAQUE: first problem of a title plaque, or nil.`
4. **`UiKit.headerBand` fixes** (`src/client/UiKit.lua`):
   - a. Straddle branch: right after `local container, text = ensurePlaque(host)`, reset the inner padding *before* `text:SetAttribute("IconBaseLeft", nil)`: `local inner = text:FindFirstChild("HeaderInset")`; if it is a `UIPadding`, set `PaddingLeft` and `PaddingRight` to `UDim.new(0, festiveTheme.plaquePad)`. Comment: `-- CM2-PLAQUE: reset before setIcon re-reads its base, else every refresh adds the icon space again.`
   - b. Same branch: also set `text.TextSize = title.TextSize` and `text.FontFace = title.FontFace` before `setIcon`.
   - c. Replace the inline width math (`math.min(textWidth + ..., plaqueMaxWidth)` and the `hostWidth` clamp) with `local width = UiTheme.plaqueWidth(textWidth, iconSpace, hostWidth)`.
   - d. Hug branch (plaque on the Title itself): `hugWidth = math.min(logicalWidth(title), math.ceil(textWidth) + 2 * festiveTheme.plaquePad + iconSpace + festiveTheme.plaqueSlack)` and `title.TextXAlignment = Enum.TextXAlignment.Left` (the skin hugs from the left, so the text must start there). The flat branch (plaque not ready) is unchanged.
   - e. In the connections at the end of `headerBand`, add `title:GetPropertyChangedSignal("TextSize"):Connect(refresh)` and the same for `"FontFace"`.
5. **Probe kind `plaque`** (`src/client/UiKit.lua`, probe section). New `local function probePlaques(gui: ScreenGui, problems: { string }): number`, called from `probe` for each matching gui after `probeGui`; sum into a new result field `plaqueChecked` (number). Per gui:
   - `local image = UiSkins.content("plaque")`; return 0 when nil.
   - For every descendant `ImageLabel` named `"Skin"` with `Image == image`, `AbsoluteSize.X > 0`, `AbsoluteSize.Y > 0` and not `isHidden(skin)`: `host = skin.Parent` (a `GuiObject`, else skip). Drawer = `host:FindFirstChild("PlaqueText")`, else `host:FindFirstChild("KitText")`, else `host` when it is a `TextLabel`/`TextButton`. Skip when the drawer is not a TextLabel/TextButton, its `Text == ""` or `TextTransparency >= 1`. Count it.
   - `pad` = sum of the drawer's `UIPadding` children offsets (left, right, top, bottom). `text = UiTheme.textExtent(localBox(drawer, gui), pad, drawer.TextBounds.X, drawer.TextBounds.Y, drawer.TextXAlignment.Name, drawer.TextYAlignment.Name)`.
   - `icon` = `localBox` of the drawer's child `"IconBadge"` or `"Icon"` (GuiObject, not hidden), else nil.
   - `close`: `window = if host:FindFirstChild("Open") then host else findWindow(host)`; the first descendant `GuiButton` of `window` with attribute `KitKind == "close"`, not hidden, size > 0 → its `localBox`; else nil.
   - `kind = UiTheme.plaqueProblem(localBox(skin, gui), text, icon, not drawer.TextFits, close)`; when non-nil report `string.format("%s plaque %s text %s in %s", probeName(drawer), kind, probeNumbers(text), probeNumbers(localBox(skin, gui)))` (respecting `PROBE_MAX_PROBLEMS`).
   - `textFits` and the other probe kinds stay unchanged.
6. **`docs/TEST_PLAN.md` J**: append `Title plaques: `UiTheme_Test` plaque cases; Studio probe kind `plaque` (CM2-PLAQUE).`

## Tests (headless)
In `tests/studio/Cases/UiTheme_Test.lua` (existing style, `box(x, y, w, h)` helper):
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | `plaque width fits the title and clears the close X` | `plaqueWidth(161, 28, 0) == 219`; `plaqueWidth(161, 28, 300) == 180`; `plaqueWidth(400, 28, 1000) == 360`; `plaqueWidth(160.4, 0, 600) == 191`; `plaqueWidth(161, 28, 100) == 0` |
| UiTheme_Test | `text extent follows padding and alignment` | box `(100, 0, 217, 44)`, pad `{left=42,right=14,top=0,bottom=0}`, bounds 161x20: Left → `(142, 12, 161, 20)`; Center → `x == 142`; Right → `x == 142`; pad left 70, Left → `x == 170` |
| UiTheme_Test | `plaque problem catches the CM2-PLAQUE readings` | plaque `(100,-22,217,44)`: pre-fix text `(170,-10,161,20)` (padding 70) → `"text"`; post-fix `(142,-10,161,20)` → nil; KID2a truncated → `"trunc"`; icon `(300,-10,20,20)` → `"icon"`; close `(300,-8,44,44)` with text fitting → `"close"`; close `(400,-8,44,44)` → nil |

## Playtest (Studio, via playtester)
Instance `230fae60-3e4c-464e-9e11-822d761af053`, place 92354134900807, desktop 1564x730. No runner step: smoke run (`mode = "smoke"`), then P0-P5 through the client hook `Players.LocalPlayer.StudioUiHook:Invoke(action, path)` and MCP reads.
0. **Stale-script check first** (Rojo once dropped a `SavePicker` update, PROGRESS CM2-SPAWNc). In Edit mode, for each changed script compare `#Source` with the disk byte count (`wc -c`, also the LF-only count `tr -d '\r' < f | wc -c`): `StarterPlayer.StarterPlayerScripts.Client.UiKit` vs `src/client/UiKit.lua`, `ReplicatedStorage.Shared.UiTheme` vs `src/shared/UiTheme.lua`, `ServerStorage.UnitTest.Cases.UiTheme_Test` vs `tests/studio/Cases/UiTheme_Test.lua`. Each must equal one of the two counts. On a mismatch: stop, make sure one `rojo serve default.project.json` process runs, re-check; still stale → report BLOCKED (no FAIL verdicts from a stale copy).
1. Open Quests, close and reopen it 5 times → after each open, `QuestUI/QuestPanel/TitlePlaque/PlaqueText/HeaderInset.PaddingLeft.Offset == 42` (14 + 20 + 8; 14 while the quests icon is not ready, then say so; pre-fix code grows it by 28 per refresh). Record the five values (accept (a)).
2. With Quests open: `probe "QuestUI"` → `plaqueChecked >= 1`, 0 problems. Then set that `PaddingLeft` to `UDim.new(0, 70)` by MCP (the pre-fix state after two refreshes), `probe "QuestUI"` → one problem with kind `plaque text` (accept (c), recorded failing reading); close and reopen Quests → `PaddingLeft` back to 42 and `probe "QuestUI"` 0 problems.
3. Open each window and capture its title, then `probe ""` 0 problems and `plaqueChecked` ≥ the number of open plaques: Quests, Advent, Event, finder, save picker (and its delete-confirm title), friend code pad, Shop, Team, Lot Manager, Music, Stocking bar header, Break area header (where reachable in the solo test).
4. Per window read the `TitlePlaque` box and the `PlaqueText` text extent: text inside the plaque, plaque clear of the close X (the probe proves it; record the numbers for Quests, Advent, Event).
5. 1920x1080 and 1024x710: repeat P3 with the Studio device emulator if its desktop presets are available; else queue P3 at both sizes and phone 666x374 (PC-14) in "Studio-Test ausstehend".

## Acceptance
- Checks: `lune run tools/check.luau` PASS (stylua --check, selene, headless tests, rojo build); test count = the last PROGRESS count + 3 (982 → 985 at plan time).
- (a) Cause recorded: this plan's Diagnosis plus the P1 readings go into the PROGRESS entry.
- (b) P3/P4 PASS at 1564x730; 1920x1080, 1024x710 and phone 666x374 PASS or queued in "Studio-Test ausstehend" with the reason.
- (c) P2: kind `plaque` fails on the injected pre-fix padding and passes after; the KID2a truncation is covered by the `trunc` kind (headless case).
- (d) the three headless cases pass.
- (e) captures of each title at 1564x730, `probe ""` 0 problems.

## Out of scope
The plaque image and its skin (CM2-UIREF-ICONS replaces them); the general `textFits` rule; non-plaque titles (PlotPicker); `assets/art/**` (art lane CM2-HQART4); phone layout changes beyond step 4d.
