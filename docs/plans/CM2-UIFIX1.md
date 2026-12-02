# CM2-UIFIX1 — Fix the three desktop FAILs of the 2026-12-02 Studio batch

Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The Lot Manager cash pill sits 6 px left of the corner close button. The PCMENU, LMFIX and UICENTER desktop readings are taken again with the correct reference frame and pass.

## Source of truth
- PROGRESS "2026-12-02 Studio batch, desktop readings"; backlog "Studio-Test ausstehend" entries CM2-PCMENU (P1), CM2-LMFIX (L1), CM2-UICENTER (U1).
- DECISION_LOG 2026-12-02 "centred windows, HUD anchors, Batch 5 art". The owner and planner rulings: equal gaps above (from the bottom of the Roblox top bar) and below, gaps measured inside the ScreenGui safe area, the plaque counted in the window box; the tile column centred on the viewport.

## Causes (planner analysis, numbers recomputed from the code)
The ScreenGui uses `CoreUISafeInsets`. At a 1564x730 viewport the gui is 1564x672, and `TopbarInset.Max.Y` (`rise`) is 58. `AbsolutePosition` values are in gui space, below the top bar.
| Reading | Cause | Fix |
|---|---|---|
| (a) PCMENU: `TitlePlaque` y 194, h 44 over tray top 216 | By design. The plaque straddles the top edge (`Festive.plaqueOverhang` 22 = 44/2). The window box is 194..478 in a 672 gui, so the top gap is 194 and the bottom gap is 194: centred. The batch counted the straddle as a fault. | Reading only (R1) |
| (b1) LMFIX: pill right 1488, close x 1516 (28 px) | Real bug. On desktop `UiKit.cornerClose` moves the close button to the frame corner (x +20, y −20 against `managerLayout().close`). `managerLayout` still reserves the old close slot plus `GAP` 8 for the cash slot. | Code (steps 1-3) |
| (b2) LMFIX: first card 120 px below the list top | Expected value. ClipInset 8 + `cardsTop` 112 (100 px recommend band + 12) in the buy view at LW ≥ 640. The plan check is "≥ ClipInset", so it passes. | Reading only (R2) |
| (c1) UICENTER: `ManagerCash` top 28, expected 20±4 | Wrong element. 20±4 is the screen top of the HUD pill stack `ChristmasMarketUI/Hud` (hidden while the manager is open). `ManagerCash` at 28 = manager y 12 + padding 12 + (44−36)/2. | Reading only (R3) |
| (c2) UICENTER: panel centre Y 347 vs 365 | Wrong criterion. "Centre Y within 8 of viewport/2" is the tile column check. The window check uses the gaps in the gui: Quests 522,58,520,577 gives top 58−22 = 36 and bottom 672−635 = 37; Advent 502,67,560,560 gives 45 and 45; Lot Manager 12 and 12. The plaque and the top-bar inset are counted as the owner decided. | Reading only (R3) |

## Implementer tier
Tier: M. Reason: the change touches the shared `UiKit.cornerClose` used by every desktop window with a corner close, plus three test files' expectations. The work is client presentation only: no save, money or remote change.

## Skill checks
- roblox-collaboration-mode: done means verified. Record the R1-R3 readings with their numbers, and never claim a reading that was not taken.
- roblox-gui: place elements by measured `AbsolutePosition`/`AbsoluteSize`. State the reference frame: gui space under `CoreUISafeInsets`, and screen = gui + `GuiService.TopbarInset.Max.Y`.
- roblox-gui: check every element pair that shows together: the cash pill vs company, title and close (desktop corner box and phone slot).
- roblox-gui: interactive UI stays in `CoreUISafeInsets`. Only the corner close may reach `closeOut` 8 px outside the frame, as today.
- roblox-luau-core: `--!strict` stays clean; integer px box maths.

## Files
| File | Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | new `cornerCloseBox`, new local `MANAGER_CLOSE_GAP`; `managerLayout` desktop `close` and `cash` |
| `src/client/UiKit.lua` | Change | `cornerClose` takes x/y/size from `UiTheme.cornerCloseBox` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 3 new tests, plus the expectations in step 4 |

`LotManager.lua` unchanged: it places the close from `layout.close`, now equal to the corner position.

## Data and config
- `local MANAGER_CLOSE_GAP = 6`, placed after `local BUTTON_HEIGHT = 44` with the comment `-- CM2-UIFIX1: px from the desktop cash pill to the corner close (LMFIX L1)`. Value from the LMFIX L1 plan.
- No other values change. `Festive.closeSize` stays 44 and `closeOut` stays 8.

## Steps
1. `UiTheme.lua`: after `managerCashLayout`, add the following.
   ```lua
   -- CM2-UIFIX1: the desktop corner close box in the content box of a window `windowW` wide (as UiKit.cornerClose).
   function UiTheme.cornerCloseBox(windowW: number, padL: number, padT: number): Box
   	local F = UiTheme.Festive
   	return box(windowW - padL - F.closeSize + F.closeOut, -padT - F.closeOut, F.closeSize, F.closeSize)
   end
   ```
2. `UiTheme.managerLayout`: replace the `close` and `cash` lines.
   - `local close = if m.compact then box(cw - BUTTON_HEIGHT, 0, BUTTON_HEIGHT, BUTTON_HEIGHT) else UiTheme.cornerCloseBox(manager.w, padding, padding)`
   - `local cashRight = if m.compact then close.x - gap else close.x - MANAGER_CLOSE_GAP`
   - `local cash = box(cashRight - cashWidth, 0, cashWidth, BUTTON_HEIGHT)`
   - The rest is unchanged: company, tabs and body. Phones keep exactly today's boxes.
3. `UiKit.cornerClose` `apply` (lines ~1933-1935, 1947): replace the `x`/`y` formulas with `local corner = UiTheme.cornerCloseBox(logicalWidth(window), padL, padT)`, `local x, y = corner.x, corner.y`, and set `cornerSize = UDim2.fromOffset(corner.w, corner.h)`. The ancestor loop and the rest stay as they are.
4. Update existing test expectations in `UiTheme_Test.lua`:
   - In the 1920x1022 manager block (`expectBox(inner.close, 1532, 0, 44, 44)` and its neighbours):
     - close becomes `1552, -20, 44, 44`;
     - cash becomes `1326, 0, 220, 44`;
     - company becomes `376, 0, 942, 44`.
   - Any other desktop assertion that `inner.close` lies inside the content box: replace it with `expectBox(inner.close, <cornerCloseBox(manager.w, inner.padding, inner.padding)>)`. Keep every overlap check.

## Tests (headless)
In `UiTheme_Test.lua`, after the LMFIX tests. Gui model of the batch: `local m = UiTheme.metrics(1564, 672, { rise = 58, left = 200, right = 1564 })`. (input model of the batch viewport).
| Test name | Asserts |
|---|---|
| `studio batch 1564x730 windows (CM2-UIFIX1)` | `computerMenuLayout(m, 2).panel` == `568, 216, 428, 262` (main page: Lot Manager and Settings tiles); plaque top `216 − 22 == 194`; gaps `194` and `672 − 478 = 194`. `dialogLayout(m, Dialogs.Quests).frame` == `522, 58, 520, 577` (gaps 36/37). `Dialogs.Advent` == `502, 67, 560, 560` (45/45). `hudLayout(m, 0).manager` == `12, 12, 1540, 648`. `hudLayout(m, 0).hud.y + 58 == 20`. |
| `manager cash pill clears the corner close (CM2-UIFIX1)` | For 1564x672 (`m` above), 1920x1022 and 1280x720 (desktop, no topbar): `inner.close == cornerCloseBox(manager.w, 12, 12)`. For "$0", "$4,473" and "$999,999,999": `pill.x + pill.w == inner.close.x − 6`; the pill overlaps neither `close`, `company` nor `title`. At 1564x672 the screen numbers are: pill right `12 + 12 + pill.x + pill.w == 1510`, close `12 + 12 + close.x == 1516`, pill top `12 + 12 + pill.y == 28`. Phones 844x390 and 667x317: `close` and `cash` equal today's formula (`cw − 44`, `close.x − 6 − 140`). |
| `supplier first card offset at 1564x730 (CM2-UIFIX1)` | With `supplierPage({1564, 672})` → `m, W, H`: the buy view `list` and `LW = list.w − 16` give `UiTheme.ClipInset + supplierListLayout(m, LW, false, 4).cardsTop == 120`, and `LW >= 640`; the sell view gives `ClipInset + cardsTop == 8`. |

## Playtest (Studio, via playtester)
Studio now: **yes**. The owner wants the three readings re-taken; viewport 1564x730, PC-22 resolved. Studio Edit, Rojo synced, `runPlaytest {mode="smoke"}` PASS first.

Read in gui space and also report `GuiService.TopbarInset.Max.Y` (expected 58) and the ScreenGui `AbsoluteSize` (expected 1564x672). Screen y = gui y + 58. Tolerance ±2 px on every exact value.
1. **R1 (PCMENU P1):** run `usecomputer`. Expected:
   - `ComputerTray` at 568,216, size 428x262 (main page, 2 tiles).
   - `TitlePlaque` `AbsolutePosition.Y == 194`, i.e. tray y − 22: the intended straddle, not a fault.
   - Window gaps: top `194 − 0` and bottom `672 − 478`, `|diff| ≤ 8`.
2. **R2 (LMFIX L1):** run `openmanager ""`, Supplier buy view with data, `SupplierList.CanvasPosition.Y == 0`. Expected:
   - `ManagerCash` right edge (`X + SizeX`) `== CloseLotManager.AbsolutePosition.X − 6`, i.e. 1510 vs 1516.
   - The pill does not overlap `CloseLotManager` or `ManagerCompany`.
   - The first card's top − the `SupplierList` top `== 120` (ClipInset 8 + recommend band 112).
3. **R3 (UICENTER U1):**
   - Windows (gaps in the gui; box top = frame y − 22 for plaque windows):
     - `QuestPanel` 522,58,520,577 (gaps 36/37);
     - `AdventPanel` 502,67,560,560 (45/45);
     - `LotManager` 12,12,1540,648 (12/12);
     - each `|top − bottom| ≤ 8`.
   - HUD, with every window closed:
     - `Hud.AbsolutePosition.Y + 58` is 20 ±4 (the HUD pill, not `ManagerCash`);
     - `Rail` centre `Rail.Y + 58 + Rail.H/2` is within 8 of 365.
   - `probe ""` returns 0.
4. Record R1-R3 in PROGRESS under "CM2-UIFIX1". On PASS the reviewer removes the desktop parts of the PCMENU, LMFIX and UICENTER queue entries. Their phone parts (P2, L2, U2) stay for PC-14.

## Acceptance
- Checks: `lune run tools/check.luau` PASS, tests `1090/1090` (1087 + 3). `lune run tests/tools/ui_scan.luau` 0 hits.
- Studio R1, R2 and R3 PASS with the numbers above.
- Phone boxes unchanged: the phone Lot Manager tests pass without edits.

## Out of scope
- Screen centring of windows (owner: gaps from the top bar's bottom).
- Phone readings P2, L2 and U2 (PC-14).
- Other `cornerClose` windows: unchanged (`cornerCloseBox` is today's formula).
- LMSTYLE work.
- G18S.
