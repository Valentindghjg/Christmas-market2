# CM2-PLACEBAR — Placement bar layout fixes

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The "Placing <tree>" bar looks clean: the title sits inside its plaque, the reason line and "<n> trees waiting" sit below the garland, and the "R" key cap no longer covers the Rotate icon.

## Source of truth
Backlog CM2-PLACEBAR (a)-(d); DECISION_LOG 2026-12-02 "HUD at half size" (placement bar bullet); festive chrome math in `UiKit.festive` (`UiTheme.Festive`, CM2-VIBE4d); title plaque in `UiKit.headerBand` (CM2-PLAQUE, `60479c7`, landed after the RC7 build the owner saw). No owner decision needed.

Diagnosis (current code, frame without UIPadding): the garland band is y 2..22 on desktop and y 0..10 on phones. Desktop "Waiting" sits at y 8..30 (on the garland); the phone title sits at y 4..22 (on the garland). Rotate's top icon is 18 px wide but shifted 5 px right (own `IconInset` gives `PaddingLeft` 10 with "top" placement), and the 18 px key cap at `w-22` overlaps it at every width below about 64 px.

## Implementer tier
Tier: M. Reason: client UI layout across `UiTheme`, `UiKit` and `StockingMode` with new pure layout functions and tests; no save, money, inventory or remote changes.

## Skill checks
- roblox-gui: place by measured boxes; check every element pair that can show together (title plaque, garland, reason, waiting, key cap, icons, controls); reflow, don't shrink below the 12 px text floor.
- roblox-gui: phones first (667x317, 666x374, 780x281) then desktop; nothing interactive moves out of its button.
- roblox-input: the key hint shows only for `PreferredInput == KeyboardAndMouse` and keeps `GetStringForKeyCode(Enum.KeyCode.R)` (no hardcoded key names).
- roblox-localization: no new player text; existing keys `stockingPlacing`, `stockingWaiting`, `stockingBayEmpty` unchanged.
- roblox-luau-core: pure layout functions in `UiTheme` stay side-effect free and typed; boxes clamp to >= 0.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `StockingBarLayout` fields `waiting`, `garland`, `keyCap`; new boxes; `festiveGarlandBox`, `topIconBox`, `stockingKeyCap`, `UiTheme.StockingKeyCap` |
| `src/client/UiKit.lua` | Change | "top" icon placement centred (own inset `PaddingLeft` 0) |
| `src/client/StockingMode.client.lua` | Change | use `layout.waiting` and `layout.keyCap`; key cap 14 px |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 3 new tests, 2 updated expectations |
| `docs/TEST_PLAN.md` | Change | J: one sentence |

## Data and config
`UiTheme.StockingKeyCap = { size = 14, inset = 15, top = 3, textSize = 12 }` (PROVISIONAL; 12 = HUD text floor).

## Steps
1. **`UiTheme.festiveGarlandBox(frameW: number, compact: boolean): Box`** (place above `stockingBarLayout`). Mirrors `UiKit.festive` for a window without UIPadding: `k = compact and Skin.compactDecor or 1`, `side = compact and Festive.outsetCompact or Festive.outset`, `ring = Festive.ring * k`; returns `box(ring - side, ring - side - 2, frameW + 2*side - 2*ring, Festive.garlandHeight * k)` (desktop `4,2,w-8,20`; compact `2,0,w-4,10`). Comment: keep in step with `UiKit.festive`.
2. **`UiTheme.topIconBox(control: Box): Box`** = `{ x = control.x + (control.w - Icon.top) / 2, y = control.y + 3, w = Icon.top, h = Icon.top }` (no floor; matches the anchored image after step 5).
3. **`UiTheme.stockingKeyCap(rotate: Box): Box?`**: `cap = box(rotate.x + rotate.w - K.inset, rotate.y + K.top, K.size, K.size)` with `K = UiTheme.StockingKeyCap`; `icon = topIconBox(rotate)`; return `cap` when `cap.x >= icon.x + icon.w + 1`, else `nil` (shown from Rotate width 50: 1568x730 w 56, 1024x710 w 50, 844x390 w 62; hidden at 960x542 w 45 and 667x317 / 666x374 w 47; minor ruling, phones have no keyboard).
4. **`StockingBarLayout`**: add `waiting: Box?`, `garland: Box`, `keyCap: Box?`. In `stockingBarLayout` (frame boxes and control x/w unchanged):

| Mode | header | reason | waiting | rows y |
|---|---|---|---|---|
| single row (desktop, h 110) | `8,0,w-16,22` | `8,30,w-184,20` | `w-168,30,160,20` | 58 (unchanged) |
| two rows, regular (h 154) | `8,0,w-16,22` | `8,30,w-184,20` | `w-168,30,160,20` | 52 / 102 (unchanged) |
| compact (h 154) | `8,10,w-16,18` | `8,28,w-16,30` | `nil` | **60 / 108** (was 58 / 106) |

   All via `clampedBox`. `garland = festiveGarlandBox(w, m.compact)`; `keyCap = stockingKeyCap(controls.Rotate)`. Update the comment above (rows 60/108 on compact, reason below the garland). The desktop header row overlaps the garland on purpose: there the title text is hidden and the plaque straddles the top edge (`headerBand` "left").
5. **`layoutIcon`** (local in `UiKit.lua`) top branch: `pad.PaddingLeft = UDim.new(0, if own then 0 else baseLeft)` (was `baseLeft`). Only the stocking bar uses "top" (Rotate, Row, Store, Done); icon and label become centred.
6. **`StockingMode.client.lua`**:
   - `Session` gets `keyCapFits: boolean` (init `false` in the session table).
   - `onLayout`: `placeBox(header, layout.header)` and `placeBox(reason, layout.reason)` for every mode; `if layout.waiting then placeBox(waiting, layout.waiting); waiting.Visible = true; UiKit.setIcon(reason, "info", "left") else waiting.Visible = false; UiKit.clearIcon(reason) end` (replaces the `m.compact` branch and the `box.w - 168` header maths).
   - Key cap: `current.keyCapFits = layout.keyCap ~= nil`; when non-nil `placeBox(cap, layout.keyCap)`; then `cap.Visible = current.keyCapFits and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse`. `render` line uses the same expression.
   - Build: key cap `UiKit.label(..., UiTheme.StockingKeyCap.textSize)` instead of `TextSize.Small`; corner radius 4 stays.
7. **`docs/TEST_PLAN.md` J**: append "Placement bar: `UiTheme_Test` CM2-PLACEBAR cases (garland, plaque width, key cap)."

## Tests (headless)
Sizes `S` = 1568x730, 1024x710, 960x542, 720x520, 1920x1022, 844x390 and every `PHONES` entry.

| Test case file | Test name | Asserts |
|---|---|---|
| `UiTheme_Test.lua` | `placement bar text clears the garland (CM2-PLACEBAR)` | per `S`: `bar.garland` equals `festiveGarlandBox(bar.frame.w, m.compact)`; `reason.y >= garland.y + garland.h` and `reason.y >= 0`; not compact: `waiting ~= nil`, same garland check, `not overlaps(reason, waiting)`, both inside the frame; compact: `waiting == nil`, `header.y >= garland.y + garland.h`; reason and waiting end at or above the lowest control row's top (`SizeSmall.y`) |
| `UiTheme_Test.lua` | `placement bar title fits its plaque (CM2-PLACEBAR)` | longest `displayName` over `GameConfig.Trees`; `text = "Placing " .. name`; `est = math.ceil(#text * TextSize.Body * 0.62)`; desktop: `plaqueWidth(est, Icon.left + Icon.gap, frame.w) == est + 2*plaquePad + Icon.left + Icon.gap + plaqueSlack` (not capped) and `16 + that <= frame.w`; compact: `header.w >= est + 2*plaquePad + Icon.leftCompact + Icon.gapCompact + plaqueSlack`, `header.h >= TextSize.Body + 2` |
| `UiTheme_Test.lua` | `Rotate key cap clears the Rotate icon (CM2-PLACEBAR)` | per `S`: `contains(c, topIconBox(c), 0)` for Rotate, Row, Store, Done; `keyCap ~= nil` iff `Rotate.w >= 50`; when present `not overlaps(keyCap, topIconBox(Rotate))` and `contains(Rotate, keyCap, 0)`; non-nil at 1568x730, 1024x710, 844x390; nil at 667x317 |
| `UiTheme_Test.lua` (existing "compact stocking bar gives the reason two lines") | update | `pc.reason.h` 18 → 20; `regular.reason.h` 16 → 20 |

## Playtest (Studio, via playtester)
No new runner step; MCP readings plus `runPlaytest {mode="smoke"}`. Not run now (client UI only, not a milestone's last task): queue steps 1-3 in "Studio-Test ausstehend"; desktop readings are BLOCKED until PC-22 (Play viewport 1x1), phone readings until PC-14.
1. Desktop 1568x730 (also 1024x710), ready save, a delivered bay with trees, open placement. Read `StockingUI/StockingBar`: `TitlePlaque` `AbsoluteSize` vs `PlaqueText.TextBounds` (inside, `TextFits` true); `Garland` box vs `Reason`, `Waiting` boxes (no intersection, both below the garland); `KeyCap` vs `Rotate/Icon` boxes (no intersection, both inside `Rotate`); `probe "StockingUI"` 0 problems, `plaqueChecked >= 1`; screenshot.
2. Same at an empty bay (reason "This bay is empty now." with the info icon); screenshot.
3. Phone 844x390 and 667x317 (PC-14): `Header` text inside its plaque skin; header and `Reason` below the `Garland`; `KeyCap` hidden at 667x317; `probe "StockingUI"` 0 problems.
4. `runPlaytest {mode="smoke"}` PASS (runs with the batch).

## Acceptance
- Checks: `lune run tools/check.luau` PASS; test count = baseline + 3 (1032/1032 from 1029).
- Backlog (a)-(c) by the headless tests above; (d) by playtest steps 1-4 (queued).
- `BreakAreaMode` inherits the new header/reason boxes (no code change; its bar grows 2 px on phones).

## Out of scope
Icon art for the bar (CM2-PLACEICONS; do not touch `assets/ui/raw/`), plaque internals of `headerBand`, other windows' garlands, the action-tile key caps.
