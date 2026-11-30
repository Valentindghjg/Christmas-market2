# CM2-UIPOLISH — mini-card crash, full-width snow caps, calm Open pill

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Closing windows works again while reminder cards are due; snow caps span every tile edge to edge; the HUD Open pill is calm and sits below the sign's snow.

## Source of truth
Owner Studio screenshot 2026-11-28 23:35 (two UI bugs), the UI session's read-only review against 1684902 (items 1, 3, 4, 5), CM2-RAILSKIN, CM2-UICLIP (ClipInset rules unchanged).
Causes (verified):
- A (launch blocker): `UiController.client.lua:194` and `:198`. stylua merged two statements into `table.insert(wanted, miniAdvent)(...).Text = ...`, which calls nil, so `updateMiniCards` errors. `ModalCoordinator.notify` (`ModalCoordinator.lua:26`) calls listeners without pcall, so release, closeAll and setBase stop part-way (windows stay open, cleanup is skipped).
- B: `UiKit.snowCap` (`UiKit.lua:1292`) places the cap at (0,0), size (1,0) inside the padded box. `setIcon` sets PaddingLeft ≈ 44 on rail tiles, so the left strip has no snow. Windows and the HUD sign use `festive`, which already offsets by the padding, so they have no gap. Mini cards use `snowCap` and get the fix too.
- C: the sign's SnowCap (`festive`, ZIndex decor -1) reaches 12 px (compact 6) into the content; the Lot chip box starts at y 0, so the opaque pill covers the snow.

## Implementer tier
Tier: M. Reason: client UI across UiKit, UiTheme, UiController and Tutorial, plus a shared ModalCoordinator change used by every window; no save, money or remote change.

## Skill checks
- gui: nothing clips at 1024x710 or on phones 667x317 and 666x374; `probe ""` 0 problems; rail ClipInset, `RailInset` and `hudLayout` rail math unchanged.
- gui: Open, Paused and Closed differ in fill, text colour and dot, never in hue alone.
- gui: snow overhang stays inside the rail ScrollingFrame: desktop rail inset 6 ≥ overhang 2 + hover growth 1.5; on compact (inset 0) the overhang is 0.
- localization: no new keys; pill text stays `hudLotOpen`/`hudLotPaused`/`hudLotClosed`.
- no `rbxassetid` in `src/client` (`ui_scan` 0); snow pieces only via `UiSkins.content`.
- luau-core: a listener error is caught by pcall and warned, never swallowed silently; the order of the remaining listeners is unchanged.
- tooling: the merge guard is a parsed headless check that counts toward the total, not just an exit code.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/client/UiController.client.lua` | Change | split merged statements; pill style; dot |
| `src/shared/ModalCoordinator.lua` | Change | pcall in notify |
| `src/client/UiKit.lua` | Change | snowCap padding and overhang; setCardKind textColor; plaque ZIndex |
| `src/shared/UiTheme.lua` | Change | `snowOverhang`, `snowCapBox`, `signSnowClear`, Lot chip box |
| `src/client/Tutorial.client.lua` | Change | drop `UiKit.card(bar)` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 2 tests |
| `tests/studio/Cases/ModalCoordinator_Test.lua` | Change | 1 test |
| `tests/headless/run.luau` | Change | merge guard |

## Data and config
- `UiTheme.Festive.snowOverhang = 2` (PROVISIONAL, px each side, desktop).
- `UiTheme.snowCapBox(padLeft: number, padRight: number, padTop: number, overhang: number): { x: number, y: number, w: number }` returns `x = -padLeft - overhang`, `y = -padTop`, `w = padLeft + padRight + 2 * overhang` (offset added to scale 1).
- `UiTheme.signSnowClear(compact: boolean): number` = `math.max(0, (Festive.snowHeight - Festive.ring) * k)`, k = `Skin.compactDecor` when compact, else 1 (12 desktop, 6 compact).

## Steps
1. **A, crash.** In `updateMiniCards`, each branch becomes three statements:
   `table.insert(wanted, miniAdvent)` / `local sub = miniAdvent:FindFirstChild("Sub") :: TextLabel` / `sub.Text = localizedFormat("miniAdventSub", doorCount)`; the same for `miniDaily` with `localized("miniDailySub")`. Run stylua; the lines must stay separate.
2. **A, coordinator.** `notify`: `local ok, err = pcall(listener)`; on failure `warn("[ModalCoordinator] listener failed: " .. tostring(err))` and continue with the next listener.
3. **A, guard.** In `run.luau`, after the Notify check, add a block in the same style (`total += 1`, PASS/FAIL print) named `src > no merged call statements`. It walks every `.lua` file under `src`, strips `%-%-.*$` from each line and fails, listing `path:line`, on any match of `[%w_%]]%b()%([%w_]`. (Checked: today it matches exactly lines 194 and 198, not `end)()` or the gsub pattern string.)
4. **B, snowCap.** New signature `UiKit.snowCap(target: GuiObject, height: number, overhang: number?)`. Store the attributes `SnowHeight` and `SnowOverhang` (default `UiTheme.Festive.snowOverhang`) on the target. A local `relayout()` reads them and `paddingOf(target)`, calls `UiTheme.snowCapBox`, then sets `cap.Position = UDim2.fromOffset(b.x, b.y)` and `cap.Size = UDim2.new(1, b.w, 0, height)` and calls `layoutSnow`. Bind once per target (weak-keyed `snowBound` table): `watchPaddings(target, {}, relayout)` plus `UiSkins.onReady(relayout)` with the existing Parent check. Every call runs `relayout()`. Cap ZIndex stays `zLayer.icon`.
5. `styleRailButton`: `UiKit.snowCap(railButton, 10 * k, if compact then 0 else UiTheme.Festive.snowOverhang)` (k as today). The mini-card call stays `UiKit.snowCap(card, 10)` (default overhang; not clipped). `festive` is unchanged: its snow already spans frame + 2 × outset.
6. **C, layering.** In `hudLayout`, the `Lot` chip box becomes `box(x, clear, def.width, CHIP_HEIGHT - clear)` with `clear = UiTheme.signSnowClear(m.compact)`; widths, x and the other chips are unchanged. The pill now starts under the snow (no ZIndex change on the sign).
7. **C, calm pill.** `UiKit.setCardKind(frame, kind, tint, textColor: string?)`: when `kind == "tint"` and `textColor` is given, `TextColor3 = colors[textColor]` and `skinWith(frame, piece, color, false)` (no outline); otherwise as today. In `updateReady`: ready → `setCardKind(lotStatusLabel, "tint", "Sand", "DarkText")`; paused → `"Gold"`; closed → `"Muted"` (both as today, no textColor). The initial call (line 76) stays Muted.
8. Dot: once, after the pill setup, a Frame `OpenDot` in `lotStatusLabel`: size 8×8, `BackgroundColor3 = colors.Valid`, BorderSizePixel 0, UICorner `UDim.new(0.5, 0)`, AnchorPoint (0, 0.5), Position `UDim2.new(0, 10, 0.5, 0)`, ZIndex `zLayer.icon` (take it from `UiTheme.Skin.z.icon`), Active and Interactable false. `updateReady` sets `OpenDot.Visible = ready`.
9. **Plaque.** `ensurePlaque`: `container.ZIndex = zLayer.icon` (was `zLayer.skin`), so the content's top rows no longer draw over the plaque's lower half.
10. **Tutorial.** Delete `UiKit.card(bar)` (line 36); keep `UiKit.festive(bar, { garland = false })`.
11. Grep `UiKit.snowCap(` afterwards: only the two callers above.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | snow cap spans the tile (new) | `snowCapBox(44,0,0,2)` → x −46, y 0, w 48; for tile width 136: `44 + x == -2` and `(136 − 44 − 0) + w == 140`; `snowCapBox(0,0,0,0)` → 0, 0, 0; `snowCapBox(10,6,4,2)` → x −12, y −4, w 20 |
| UiTheme_Test | Open pill clears the sign snow (new) | `signSnowClear(false) == 12`, `signSnowClear(true) == 6`; every MATRIX size: Lot chip `box.y == signSnowClear(m.compact)`, `box.y + box.h == 36`, `box.h >= 24` |
| ModalCoordinator_Test | a failing listener does not stop the others (new) | two `onChange` listeners, the first errors; `claim("Team", fn)` raises nothing and the second ran once |
| run.luau | src > no merged call statements (new) | 0 matches |
| UiTheme_Test | "HUD chips fill the strip", status-below-chips, no-negative-size | unchanged, PASS |

## Playtest (Studio, via playtester)
No new runner step; read-only client reads through `StudioUiHook` plus a screenshot, with the smoke run. Desktop 1024x710, after `CompanyReady`.
1. With `DailyClaimable` true (Studio fixture or claimable state): open and close Shop, then the Lot Manager → each window hides, Output has no "attempt to call a nil value", and `MiniDaily` is visible after the close.
2. For each visible rail button: `SnowCap.AbsolutePosition.X == button.AbsolutePosition.X − 2` (±1) and `SnowCap.AbsoluteSize.X == button.AbsoluteSize.X + 4` (±1). Report a table: name, cap x and width against tile x and width.
3. `ChristmasMarketUI/Hud/SnowCap`: left edge ≤ Hud left edge, width ≥ Hud width. `LotStatusLabel.AbsolutePosition.Y − Hud.AbsolutePosition.Y == 12` (±1), so the pill starts below the snow.
4. Open: `LotStatusLabel.BackgroundColor3` or its skin tint is Sand, the text colour is DarkText, `OpenDot.Visible` is true. Closed (before a save is chosen): Muted fill, Cream text, `OpenDot.Visible` false.
5. `probe ""` → 0 problems, at 1024x710 and phones 667x317, 666x374 (on phones step 2 expects cap x = tile x and width = tile width).
6. Screenshots of the rail and the sign at 1024x710; describe the snow edges and the pill.

## Acceptance
- `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` = previous count + 4, all pass; `lune run tests/tools/ui_scan.luau` 0 hits; `rojo build`.
- No `)(` merge in `src`; a throwing modal listener no longer blocks window close.
- Rail tiles and mini cards: snow from −2 to width + 2 on desktop, flush on phones; windows and the sign are unchanged.
- The Open pill is Sand with dark text and a sage dot and sits below the snow; Paused and Closed are as before.

## Out of scope (follow-ups for the backlog)
- SkinPreload drops a Success that arrives after settle. A fix must keep the listeners past settle, which breaks the "settled never changes" contract and the listener release; this needs its own plan.
- Toast flat-path tween puts a rectangle under the pill skin.
- `cornerClose` ignores ancestor Scale (TeammateFinder Close flickers).
- Hover tint sticks on buttons hidden while hovered.
- Snow above content on windows; new art or uploads.

## Amendment 1 (2026-11-30, queued Studio step 5 failed)
**Cause: the probe, not the game UI.** CM2-HUDSIGN (33f4e12, after this task) deliberately raises the HUD into the free part of Roblox's top-bar row (`raised = margin + side - topbar.rise`: 12 + 12 - 58 = -34 at 1564x730). `probeGui` still checks every text against the gui box `0,0,w,h` only, so the four Hud texts (y -34 / -22) are flagged "screen". Tier for this amendment: S (test-hook probe plus a pure helper; no save, money or remote change).

| Where | Exact change |
|---|---|
| `src/shared/UiTheme.lua`, after `contains` | `function UiTheme.onScreen(guiBox: Box, topbar: Topbar, box: Box, tolerance: number): boolean`: true if `contains(guiBox, box, tolerance)`; else, when `topbar.rise > 0`, let `left = math.max(guiBox.x, topbar.left)`, `right = math.min(guiBox.x + guiBox.w, topbar.right)` and return `contains({ x = left, y = guiBox.y - topbar.rise, w = right - left, h = guiBox.h + topbar.rise }, box, tolerance)`; else false. |
| `src/client/UiKit.lua` | New local `topbarOf(gui: ScreenGui): UiTheme.Topbar` above `onLayout` returning `{ rise = inset.Max.Y, left = inset.Min.X - x0, right = inset.Max.X - x0 }` (the exact body now inline in `onLayout`); `onLayout` calls `UiTheme.metrics(size.X, size.Y, topbarOf(gui))`. |
| `UiKit.lua` `probeGui` | `local topbar = topbarOf(gui)` next to `guiBox`; the screen check becomes `if not scrolls and not UiTheme.onScreen(guiBox, topbar, box, 1) then` (report string unchanged). Clip, stroke and rail checks unchanged. |

No new player text, no new config key, `ui_scan` stays 0. None of the ONB1 working-tree files is touched.

### Test (headless, UiTheme_Test, new case "probe screen check accepts the free top-bar row")
`g = {x=0,y=0,w=1564,h=672}`, `tb = {rise=58,left=160,right=1564}`, `none = {rise=0,left=0,right=1564}`:
- truthy with `tb`, tolerance 1: `{1098,-34,116,36}`, `{1220,-34,72,36}`, `{1298,-34,136,36}`, `{1440,-22,100,24}`, `{10,10,50,20}`.
- falsy: `{1098,-34,116,36}` with `none`; with `tb`: `{100,-34,116,36}` (left of 160), `{1098,-70,116,36}` (above the row), `{1500,-34,100,36}` (past the right edge), `{10,660,50,20}` (below the gui).

### Playtest (replaces step 5 only)
5. Desktop 1564x730 (or the Studio window size) and 1024x710: `probe ""` → 0 problems; read `GuiService.TopbarInset` and `Hud.AbsolutePosition.Y` (expect Hud above the gui top on desktop). Phones 667x317, 666x374: `probe ""` → 0 problems. Any remaining problem: report it verbatim, FAIL.
Steps 1-4 and 6 stay queued as they are.

### Acceptance (amendment)
`stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` = previous count + 1, all pass (937 with the ONB1 tree); `ui_scan` 0; `rojo build`.
