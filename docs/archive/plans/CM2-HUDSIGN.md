# CM2-HUDSIGN — HUD status sign inside the right edge, up in the top-bar row

## Goal
The sign (wood frame, snow cap) sits fully on screen with the normal margin on the right and rises into the free right part of Roblox's top-bar row; the toast, the reminder cards, the tutorial bar, the dialogs and the Lot Manager move up with it.

## Source of truth
Owner chat 2026-11-29 (1920x1080 screenshot). Keeps CM2-UIPOLISH (signSnowClear 12/6, snowCapBox), CM2-VIBE4e, CM2-UVF13. Note: the sign's festive snow has no side overhang (only `UiKit.snowCap` has one), so the outer box is the box plus the ring.

## Implementer tier
Tier: S. Reason: UI layout math and client wiring in existing patterns; no save, money or remote change.

## Skill checks
- roblox-gui: guis stay on `CoreUISafeInsets`; the sign alone draws above the gui top, only where `GuiService.TopbarInset` (Rect, screen px) is free.
- roblox-gui: TopbarInset changes at runtime: re-layout on `GetPropertyChangedSignal("TopbarInset")`.
- roblox-gui: the sign stays non-interactive (Frame `Active` false); no button enters the top-bar row.
- Project: all px live in `UiTheme` (ui_scan 0), no new player text, test hooks and `ChristmasMarketUI.Hud` path unchanged.

## Files
| File | Change |
|---|---|
| `src/shared/UiTheme.lua` | Topbar type, metrics arg, sign box, layout deltas |
| `src/client/UiKit.lua` | `onLayout` passes the top-bar row |
| `src/client/UiController.client.lua` | sign outset from UiTheme |
| `tests/studio/Cases/UiTheme_Test.lua` | 2 new tests, 1 baseline update |

## Data and config (PROVISIONAL)
- `UiTheme.Festive.signOutsetBottom = 4` (replaces the literal in UiController).
- `export type Topbar = { rise: number, left: number, right: number }`: rise = px of the top-bar row above the gui top; left/right = its free span in gui x.
- `Metrics` gets `topbar: Topbar`.

## Steps
1. `UiTheme.metrics(width, height, topbar: Topbar?)`: store `topbar = topbar or { rise = 0, left = 0, right = w }` (values floored, rise clamped ≥ 0).
2. New `UiTheme.signOutset(compact: boolean): number` = `Festive.ring * (compact and Skin.compactDecor or 1)` (12 / 6).
3. `hudLayout`: `side = signOutset(m.compact)`; `hud.x = m.width - m.margin - side - stripWidth`. `below = m.margin + side`; `raised = below - m.topbar.rise`. Use `raised` when `m.topbar.rise > 0 and hud.x - side >= m.topbar.left + GAP and m.width - m.margin <= m.topbar.right`, else `below`. New field `sign = box(hud.x - side, hud.y - side, hud.w + 2*side, hud.h + side + Festive.signOutsetBottom)` (add to `HudLayout` type). Toast y = `math.max(m.margin, hud.y + hud.h + GAP)`. Desktop manager top = `toast.y + Festive.plaqueOverhang`. CM2-UVF13 overflow still measures against `hud.x - GAP` (unchanged formula).
4. Replace `m.margin + HUD_HEIGHT + GAP` with `UiTheme.hudLayout(m, 0).toast.y` in `tutorialBarLayout` (both branches) and in `dialogLayout` line ~1032. `miniCardBoxes` is unchanged (it follows `hud`).
5. `UiKit.onLayout`: `local inset = GuiService.TopbarInset`; `local x0 = gui.AbsolutePosition.X`; pass `{ rise = inset.Max.Y, left = inset.Min.X - x0, right = inset.Max.X - x0 }` to `metrics`. Also connect `GuiService:GetPropertyChangedSignal("TopbarInset")` to `apply`; return the AbsoluteSize connection as today.
6. UiController: `updateSignOutset` sets `festiveOptions.outset = UiTheme.signOutset(compact)`; `outsetBottom = UiTheme.Festive.signOutsetBottom`.

## Tests (headless)
| Test | Asserts |
|---|---|
| new "status sign keeps the right margin" | For MATRIX, PHONES, 1920x1080, 1366x768, 1024x710 without topbar: `sign.x + sign.w == m.width - m.margin`, `sign.y == m.margin`, sign inside the gui, `sign.w == hud.w + 2*signOutset`; toast and `miniCardBoxes(m, 2)` do not overlap `sign`, `toast.y >= sign.y + sign.h + 4`. |
| new "status sign rises into the free top-bar row" | Same sizes, topbar `{ rise = 58, left = 160, right = w }` (phones `rise = 44`): `sign.y == m.margin - rise` (snow top = margin from the screen top), right edge as above, `sign.x >= 160 + 8`; toast y ≥ `m.margin`, toast and mini cards clear of `sign`, mini cards inside; tutorial bar and every dialog frame clear of `sign`. Negative cases at 1920x1080: `right = w - 40` and `left = sign.x` keep `sign.y == m.margin`. |
| "keeps every phone rail button above the thumbstick" | Update 666x316: `railButtons[5].w` 78 → 72, `rail.w` 200 → 194 (deliberate: the sign moved 6 px left; still ≥ 72). |

All other tests stay as they are; phone baselines (w/h) still hold. If another existing test fails, stop and report.

## Playtest (Studio, via playtester)
1. Smoke run, Studio window and device emulation 1920x1080 and 1366x768, then a phone (667x375 emulator).
2. Read `GuiService.TopbarInset` and `Hud.SnowCap.AbsolutePosition` / `Hud.FrameSkin` bounds → frame right edge is margin (12 / 8) px inside the screen edge, snow top ≈ margin below the screen top; screenshot shows the frame and snow not clipped and not touching Roblox's buttons.
3. Trigger a toast (place a tree) and a reminder card (DailyClaimable) → both below the sign with a gap.
4. If the sign is clipped at the gui top (no drawing in the top-bar row), stop: FAIL with a screenshot (planner amends).

## Acceptance
- `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` → 925 run, 925 passed (923 + 2), `lune run tests/tools/ui_scan.luau` 0 hits, `rojo build`.
- The owner's criteria above at all named sizes; phone deviation limited to the stated rail change.

## Out of scope
Rail, action bar and other guis' positions; new ScreenGui; sign art or sizes.

## Amendment 1 (2026-11-29, after 4 headless failures)
Scope narrowed by the main session: only the sign moves. Overrides Goal ("toast ... move up with it" is dropped), Step 3 (y part and toast/manager), Step 4 and the two new test rows. Steps 1, 2, 5, 6 and the hud.x shift stay as implemented.

| Where | Exact change |
|---|---|
| `hudLayout` | `below = m.margin` (old hud.y); `raised = m.margin + side - m.topbar.rise` (so `sign.y == m.margin - rise`). `canRise` and `sign` formula unchanged. |
| `hudLayout` toast | revert to `m.margin + HUD_HEIGHT + GAP` (drop `toastY` / `math.max`). |
| `hudLayout` desktop manager | revert `top` to `m.margin + HUD_HEIGHT + GAP + UiTheme.Festive.plaqueOverhang`. |
| `tutorialBarLayout`, `dialogLayout` | revert to origin/main exactly (no `hudLayout(m, 0).toast.y` calls). |
| `miniCardBoxes` | unchanged; it follows `hud`, so the cards rise with the sign (raised desktop: hud.y -34, cards y 54 and 124, inside the gui). |
| UVF13 rail overflow | unchanged (`hud.x - GAP`); keep the documented 666x316 rail update (72 / 194): the frame sits 6 px left of hud.x, so the old room would touch it. |

Without a top bar the sign frame starts at `m.margin - side` (0 desktop, 2 compact) and the snow clips at the gui top: accepted (live game always has a top bar).

### Tests (replace the two new rows)
- Remove `expectClearOfSign`; add `local function expectSignClear(m, sign, label)` that checks toast, `miniCardBoxes(m, 2)`, `hudLayout(m, 5).rail` and every `hudLayout(m, 5).railButtons[i]` offset by the rail position (`box(rail.x + b.x, rail.y + b.y, b.w, b.h)`) with `expect.falsy(UiTheme.overlaps(x, sign), label .. " <name>")`, plus `toast.y >= sign.y + sign.h + 4`. `label = string.format("%dx%d %s", w, h, "plain"|"raised")`, so a failure prints its case. If `expect.falsy` takes no message argument, `error(label)` before the assert on failure.
- "status sign keeps the right margin" (no top bar, all `signSizes()`): `sign.x + sign.w == m.width - m.margin`, `sign.y == m.margin - UiTheme.signOutset(m.compact)`, `layout.hud.y == m.margin`, `sign.w == hud.w + 2*signOutset`, `sign.x >= 0`, then `expectSignClear(..., "plain")`.
- "status sign rises into the free top-bar row" (topbar `{ rise = 58|44, left = 160, right = w }` as before): `sign.y == m.margin - rise`, same right-edge equality, `sign.x >= 160 + 8`, `expectSignClear(..., "raised")`; toast box equals the no-top-bar toast box (unmoved). Negative cases unchanged in setup but assert `hud.y == m.margin` (sign.y `== m.margin - 12`).
- No tutorial-bar or dialog check (phone dialogs are centred modals and may cover the sign by design).

### Acceptance (replaces the count)
All pre-existing tests unchanged except the 666x316 rail row → headless 925 run, 925 passed. If (1)-(3) still fail, stop and report the values.
