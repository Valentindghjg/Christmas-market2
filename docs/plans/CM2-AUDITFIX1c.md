# CM2-AUDITFIX1c — Goal line that stays and leads to the right button; HUD fixes

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The current goal stays visible as the HUD goal card; tapping a Parking, Hire, Lot or HQ goal opens the Lot Manager on the right tab with the buy button highlighted. Phone rail tiles keep short labels, the lot picker shows the right controls, the empty crate leads to the decor shop, and once a hint names where Saves, team and sound live.

## Source of truth
`docs/audit/CM2-AUDIT1.md` AU-03, AU-04, AU-37, AU-38, AU-39, AU-40 (A-03, A-04, C-01, C-02, C-06, C-07); base-chat rulings C-01, C-02, C-07 (2026-12-07). Depends on CM2-AUDITFIX1a (`UiKit` additions, `WorldLabels` toast).

## Implementer tier
Tier: M. Reason: client navigation across the HUD, the Lot Manager and two tabs plus a retrying focus, no server or schema change.

## Skill checks
- gui: the permanent goal card must not overlap the rail, sign, boost chips, reminder cards or storm banner at 666x316, 666x374, 1280x662, 1920x1022 (test below).
- gui: a button is not an authority boundary; the route only opens UI, purchases stay server-checked.
- input: show controls from `UserInputService.PreferredInput`, observed with `GetPropertyChangedSignal`; no Xbox button names.
- localization: new keys en and de within their classes.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GoalRoute.lua` | New | Goal kind → tab, cards, button; tap action |
| `src/shared/UiTheme.lua` | Change | `railCount`, `plotPickerHintKey` |
| `src/client/LotManager.lua` | Change | `focus`, `focusReport`, `selected` |
| `src/client/UiKit.lua` | Change | `highlight`, `railAlert` text, local toast |
| `src/client/UiController.client.lua` | Change | Sticky goal, tap routing, settings hint, hook |
| `src/client/WorldLabels.client.lua` | Change | Shows local toasts |
| `src/client/QuestPanel.lua`, `src/client/AdventPanel.lua` | Change | Compact rail count |
| `src/client/PlotPicker.lua` | Change | Hint by input |
| `src/client/DecorCratePanel.lua` | Change | "Buy decor" button |
| `src/shared/Localization.lua` | Change | 4 new keys |
| `tests/studio/Cases/GoalRoute_Test.lua` | New | Pure tests |
| `tests/studio/Cases/UiTheme_Test.lua`, `Localization_Test.lua` | Change | New cases; new keys in the class lists |
| `tests/studio/Playtest/Steps/AuditFix.lua` | Change | Steps 124-126 |

## Data and config
- `GoalRoute.Routes` (frozen): `ParkingTier = { tab = "Land", cards = { "Land_Parking" }, button = "Buy" }`, `LotExpansion = { tab = "Land", cards = { "Land_LotExpansion" }, button = "Buy" }`, `HqLevel = { tab = "Land", cards = { "Land_HQ" }, button = "Buy" }`, `HireStaff = { tab = "Employees", cards = { "Staff_Cashier", "Staff_LotWorker", "Staff_Netter", "Staff_Cashier2", "Staff_LotWorker2", "Staff_Cashier3", "Staff_LotManager" }, button = "Hire" }`.
- `GoalRoute.Focus = table.freeze({ highlightSeconds = 4, tries = 10, tryEvery = 0.1, pad = 8 })`; `GoalRoute.SettingsHintStep = 3`.
- New keys (en / de; class):

| Key | en | de | Class (test list) |
|---|---|---|---|
| `plotPickerHintTouch` | Tap ◀ ▶ to look | Tippe ◀ ▶ zum Schauen | HINT_KEYS |
| `plotPickerHintGamepad` | Shoulder buttons to look | Schultertasten zum Schauen | HINT_KEYS |
| `decorCrateShopButton` | Buy decor | Deko kaufen | LABEL_KEYS |
| `settingsHintToast` | Team, saves, sound: Computer > Settings | Team, Spielstände, Ton: Computer > Einstellungen | TOAST_KEYS |

## Steps
1. `GoalRoute.forGoal(goal: any): Route?` = nil unless `goal` is a table with `complete ~= true` and `Routes[goal.kind]`. `GoalRoute.tapAction(goal: any): "Claim" | "Route" | "None" | "Quests"`: not a table → "Quests"; `complete == true` → "Claim"; `forGoal` → "Route"; else "None". `GoalRoute.settingsHintDue(collectedStep: unknown): boolean` = `collectedStep == SettingsHintStep`.
2. `UiKit.highlight(button: GuiButton, seconds: number)`: sets attribute `KitHighlight = true`, its `Outline` UIStroke to `colors.Gold`, thickness `UiTheme.Style.StrokeSelected + 1`; after `seconds` (token-guarded) calls `UiKit.setSelected(button, button:GetAttribute("KitSelected") == true)` and clears `KitHighlight`.
3. `LotManager` `Manager` gains `selected(): string`, `focus(route): ()` and `focusReport(): { card: string?, button: string? }`. `focus`: `select(route.tab)`, `open()`, then in `task.spawn` up to `tries` times every `tryEvery`: in the tab's page frame take the first name in `route.cards` whose descendant (`FindFirstChild(name, true)`) is a visible GuiObject with a visible descendant GuiButton named `route.button`; scroll its nearest `ScrollingFrame` ancestor so the card is inside (`TutorialHint.scrollDelta` with `pad`, on X when `ScrollingDirection` is X, else Y); `UiKit.highlight(button, highlightSeconds)`; store the report; stop. No match after the tries: report `{}`.
4. `UiController`:
   - `computeGoal`: `sticky = key ~= nil` for ladder and quest goals (C-02). `canPop` is unchanged (the card still hides in the tutorial, under windows, the computer, the details, the hint bar and a toast).
   - `goalSlot` tap: `GoalRoute.tapAction(ladderGoal)`: "Claim" → today's claim code; after a successful claim, if `settingsHintDue(collectedStep)` and not yet shown this session, `task.delay(4, UiKit.showLocalToast, "settingsHintToast")`. "Route" → `UiKit.closeModals()`, `setDetailsOpen(false)`, `manager.focus(GoalRoute.forGoal(ladderGoal))`. "None" → nothing. "Quests" → `UiKit.pressRail("QuestsButton")`.
   - Studio hook `goalroute(kind)`: route = `GoalRoute.Routes[kind]` (unknown → `{ ok = false, errorCode = "UnknownKind" }`); close modals; `manager.focus(route)`; `task.wait(1.5)`; return `{ ok = true, open = manager.isOpen(), tab = manager.selected(), card = report.card, highlighted = <button KitHighlight == true> }`.
5. `UiKit.showLocalToast(key: string)` and `UiKit.onLocalToast(fn)`; `WorldLabels` registers a listener that calls `showToast(UiKit.localized(key), false, key)` once no centre toast is visible (poll 0.5 s, give up after 30 s).
6. `UiTheme.railCount(compact: boolean, count: number): (boolean, string?)`: regular → `(count > 0, nil)`; compact → `(false, tostring(math.min(count, 99)))` when `count > 0`, else `(false, nil)`. `UiKit.railAlert(railButton, shown, text: string?)`: `text` nil → `questsNewBadge` as today.
   - `QuestPanel`: one `applyRail()` used by `updateBadge` and `updateAlert`: `withCount, badge = UiTheme.railCount(compact, claimCount())`; label `questsButtonCount` when `withCount`, else `questsButton`; `railAlert(railButton, badge ~= nil or unseen > 0, badge)` (badge wins over "!"). `compact` = the button's ScreenGui attribute `KitCompact == true`; re-run on its change.
   - `AdventPanel.updateRail`: same with `AdventClaimable`; `railAlert(railButton, badge ~= nil, badge)`.
7. `UiTheme.plotPickerHintKey(inputName: string): string`: "KeyboardAndMouse" → `plotPickerHint`, "Gamepad" → `plotPickerHintGamepad`, else `plotPickerHintTouch`. `PlotPicker` sets the hint text from `UserInputService.PreferredInput.Name` and again on `GetPropertyChangedSignal("PreferredInput")`.
8. `DecorCratePanel`: button `EmptyShop` (`UiKit.button(grid, "EmptyShop", localized("decorCrateShopButton"), colors.Primary)`, `LayoutOrder = 1`) visible exactly when `empty` is; activated → close the crate panel, then `UiKit.pressRail("DecorButton")`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `GoalRoute_Test.lua` | routes | ParkingTier/LotExpansion/HqLevel → Land + their card; HireStaff → Employees, first card Staff_Cashier; SellTrees → nil; complete goal → nil |
| `GoalRoute_Test.lua` | tap action | nil → Quests; complete → Claim; ParkingTier in progress → Route; SellTrees in progress → None |
| `GoalRoute_Test.lua` | settings hint | due only for 3; card names match `LandTab` SPECS and `EmployeesTab` ROLES (read the constants or assert the literal list) |
| `UiTheme_Test.lua` | rail count | regular 0/3 → (false,nil)/(true,nil); compact 3 → (false,"3"); compact 120 → (false,"99") |
| `UiTheme_Test.lua` | plot picker hint key | three inputs → three keys; unknown → touch key |
| `UiTheme_Test.lua` | goal card clear at four sizes | `hudLayout(m, 4).toast` overlaps none of rail, sign, `miniCardBoxes(m, 2, 1)`, `stormBannerLayout(m).frame` at 666x316, 666x374, 1280x662, 1920x1022. If this fails, stop and report (planner amends) |

## Playtest (Studio, via playtester)
1. **124 GOAL_ROUTE** (needs "02a"): test save with tutorial Done; for each kind ParkingTier, LotExpansion, HqLevel, HireStaff the playtester calls hook `goalroute` → `open` true, `tab` Land/Land/Land/Employees, `card` = the route card (HireStaff: the first visible), `highlighted` true. The step itself only prepares the save and holds via `holdForPlaytester("124")`.
2. **125 GOAL_LINE** (needs "02a"): fresh save T, `Tutorial.Skip`, wait 30 s, hold "125": hook `goalcard` "settle" → `visible` true; read again 10 s later → still `visible` true (was hidden after 6 s).
3. **126 CRATE_SHOP** (needs "02a"): save with an empty crate; the playtester opens the crate tile → `EmptyShop` visible; press it → the decor shop panel is open, the crate closed.
4. Owner look-checks on "CM2 Phone 666x374": goal card does not cover the rail, sign or chips; Quests and Advent tiles show the plain label with the count in the red circle; the lot picker shows the touch hint; tapping the goal "Add a parking spot" opens Upgrades with Buy glowing.

## Acceptance
- Checks: `lune run tools/check.luau` green; test count = previous + new cases.
- C-01, C-02 and C-07 rulings met; no rail label clips at 666x374 (owner look).

## Out of scope
Moving Saves/team/finder/sound to the rail (CM2-SETTINGSRAIL), the Lot Manager dot (CM2-LMDOT), the computer label (CM2-COMPUTERLABEL), tab renames (1e).

## Amendment 1 (CM2-AUDIT1 part B, B-24; planner-high 2026-12-07)
The permanent goal card would show the previous save's goal after a save switch (B-24). In `UiController`, when `CompanyReady` turns false and when the active company id changes, set `ladderGoal = nil`, `goalLine = nil`, `questLine = nil`, `questKey = nil` and call `computeGoal()` (the card hides until the new summary arrives). Playtest addition to step 125: after the hold, switch to a second save (Save.Play) → hook `goalcard` shows `text` of the new save only (never the old goal text) within 10 s.

## Amendment 2 (planner-high 2026-12-07: step 8 blocker, B-24 side effect)
1. Step 8, option (b): `DecorButton` is a computer-tray button and `UiKit.pressRail` returns unless the computer is open. Add `UiKit.requestDecorShop()` and `UiKit.onDecorShopRequested(fn): () -> ()`, built exactly like `requestSupplier`/`onSupplierRequested` (own listener list, `task.spawn` per listener). `DecorShopPanel` registers its own open function (the one its tray button runs) as the listener. `EmptyShop` activated: close the crate panel, then `UiKit.requestDecorShop()` (replaces `pressRail("DecorButton")`). Works with the computer closed; no tray flash. Step 126 unchanged.
2. B-24 side effect: `QuestPanel` re-reports its goal when `CompanyReady` turns true: in that handler set a local `forceReport = true` and call `updateBadge()`; `updateBadge` reports through `onGoal` when `forceReport` is true or the text or key changed, then clears `forceReport`. So after Amendment 1 clears `questLine`, the quest fallback line returns on the same save.

