# CM2-GAMEPAD — Gamepad support

Planner Opus 5.5; implementer `implementer-high`; branch `wip/CM2-GAMEPAD` (no merge before RC10); Studio steps queued. Missing detail: stop and report.

## Goal
With a controller: focus lands in every window and B closes it; rail and tiles reachable; stocking, decor placing and break area work with pad keys and a centre reticle.

## Source of truth
PRODUCT_SPEC "Platforms"; GAME_DESIGN UI line; TEST_PLAN G4; DECISION_LOG CM2-32/33a R6. Unchanged, already fine: movement/camera, ProximityPrompts (ButtonX, radio ButtonY), PlotPicker (L1/R1/A/B), tray B close.

## Implementer tier
Tier: M. Reason: client-only input/focus logic across UiKit, four modes and a new module; no save, money or remote.

## Skill checks
- Presentation from `PreferredInput` (observed); every input route keeps working.
- One `SelectedObject` owner; entry is a visible control; reselect after rebuilds.
- Focus roots: `SelectionGroup = true`, all four `SelectionBehavior* = Stop`.
- B unwinds one layer; restore opener on close; clear selection when leaving gamepad.
- Mode bindings Pass while a selection is set; gamepad aims from screen centre with a reticle.
- Hints via `GetStringForKeyCode`/`GetImageForKeyCode`; text only via Localization keys; no remote.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GamepadFocus.lua` | New | Pure rules and key maps |
| `src/client/GamepadNav.lua` | New | Focus, B/DPad, mode bindings, reticle, hints, hook |
| `src/client/UiKit.lua` | Change | `onWindow`, `hudFrames`, `CornerClose` attribute |
| `src/client/UiController.client.lua` | Change | `GamepadNav.start()` after line 238 |
| `src/client/StockingMode.client.lua` | Change | pad bindings, centre aim, gamepad hint |
| `src/client/BreakAreaMode.lua` | Change | pad bindings, centre aim, gamepad hint |
| `src/client/DecorPlaceMode.lua` | Change | pad bindings (non-pointer sessions only) |
| `src/client/LayoutMode.lua` | Change | bar opt-out; Layout tile hidden on gamepad |
| `src/client/PlotPicker.lua` | Change | card opt-out (it has its own CAS) |
| `src/shared/Localization.lua` | Change | 2 keys (en + de) |
| `tests/studio/Cases/GamepadFocus_Test.lua` | New | 8 tests |
| `tests/headless/run.luau` | Change | register shared module, 1 client source block |
| `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md` | Change | one bullet each |

## Data and config
No GameConfig. Constants in `GamepadFocus` (PROVISIONAL, frozen):
- `ROW_PX = 8`; `RETICLE_PX = 10`; `HINT_PX = 28`.
- `Shortcuts = { Bar = "DPadUp", Rail = "DPadLeft", Tiles = "DPadDown", Back = "ButtonB" }`.
- `ModeKeys`: `Stocking = { Place = "ButtonR2", Rotate = "ButtonR1", NextSize = "ButtonY", Row = "ButtonL1", Store = "ButtonL2", GapDown = "DPadLeft", GapUp = "DPadRight" }`; `DecorPlace = { Place = "ButtonR2", Turn = "ButtonR1" }`; `BreakArea = { Place = "ButtonR2", Turn = "ButtonR1" }`. Cancel is B for every mode (generic back).
- `Forbidden = { ButtonA, ButtonX, ButtonB, ButtonSelect, ButtonStart, DPadUp, Thumbstick1, Thumbstick2 }`.
Localization (en / de), next to `stockingHintMouse` / `breakAreaHint`:
- `stockingHintGamepad = "Aim at the ground, then press %s"` / `"Auf den Boden zielen, dann %s drücken"`
- `breakAreaHintGamepad = "Aim at a spot, then press %s"` / `"Auf eine Stelle zielen, dann %s drücken"`

## Steps
1. **GamepadFocus.lua** (`--!strict`), pure:
   - `pickEntry(c: { { x: number, y: number, close: boolean } }): number?` — index; skips `close` unless all are close; lowest `floor(y / ROW_PX)`, then lowest x; nil for empty.
   - `topWindow(w: { { displayOrder: number, shownAt: number } }): number?` — highest displayOrder, tie: highest shownAt.
   - `backAction(s: { selected: boolean, selectedInBar: boolean, held: string? }): "clearSelection" | "closeModals" | "pass"` — selectedInBar → clear; held ~= nil → closeModals; selected → clear; else pass.
   - `shortcutAllowed(key: string, s: { held: string?, selected: boolean, textBox: boolean, barShown: boolean, railShown: boolean, tilesShown: boolean }): boolean` — never with `selected` or `textBox`; Bar needs `held` and `barShown`; Rail/Tiles need `held == nil` and their flag.
   - `isGamepad(preferred: string, forced: boolean?): boolean` — `forced == true` or `preferred == "Gamepad"`.
2. **UiKit.lua**: `UiKit.onWindow(listener: (Frame) -> ())` — `UiKit.window` appends `frame` to a private list; replays existing frames then each new one. `UiKit.hudFrames(): { rail: GuiObject?, tiles: GuiObject?, tray: GuiObject? }` (railFrame, actionFrame, computerTray). `UiKit.cornerClose` sets `button:SetAttribute("CornerClose", true)`. Nothing else changes.
3. **GamepadNav.lua** (`GamepadNav.start()` once, idempotent):
   - `isGamepad()` = `GamepadFocus.isGamepad(PreferredInput.Name, forced)` (forced: Studio hook only).
   - Windows from `UiKit.onWindow`, skipping frames with attribute `GamepadFocus == false`; record `shownAt = os.clock()` on Visible→true. `refocus()` via `task.defer` on: `onModalsChanged`, any window Visible change, `onComputerToggled`, PreferredInput change.
   - `refocus()`: not gamepad → clear a PlayerGui selection, owner nil. Else owner = `topWindow` of visible windows, or the tray if the computer is open. New owner: remember the opener (selection outside windows), group + Stop, select `pickEntry` over visible `Selectable` GuiButtons (`close` = attribute `CornerClose`). Owner gone: restore a visible opener, else nil. Same owner, selection nil/hidden: reselect.
   - Back: `BindActionAtPriority("CM2PadBack", ..., false, High, ButtonB)` permanently; Begin only; `backAction` → clear / `UiKit.closeModals()` and Sink, `pass` → Pass. `selectedInBar` = selection under a frame with `GamepadFocus == false`.
   - `InputBegan` shortcuts, gated by `shortcutAllowed`: DPadLeft → `pickEntry` in `rail`, DPadDown → in `tiles`, DPadUp → in the visible frame with `GamepadBar = true`; each sets group + Stop.
   - `GamepadNav.bindMode(name: string, actions: { [Enum.KeyCode]: () -> () }, reticle: boolean): () -> ()` — CAS `"CM2Pad" .. name`, High, Begin only; Pass while a selection exists, else run + Sink; reticle while bound; returns unbind. Asserts no `Forbidden` key.
   - `GamepadNav.keyText(key: Enum.KeyCode): string` — `GetStringForKeyCode(key)`, fallback `key.Name` without the `Button` prefix.
   - `GamepadNav.aimRay(): Ray` — `camera:ViewportPointToRay(size.X / 2, size.Y / 2)`.
   - ScreenGui `GamepadUI` (DisplayOrder 5, IgnoreGuiInset, no reset): centred white `Reticle` (2 px dark stroke); `RailHint`/`TilesHint` ImageLabels (`GetImageForKeyCode` DPadLeft/DPadDown, anchor (0,1), 4 px above the frame's top-left), shown only on gamepad, frame visible, no modal, no selection.
   - `UiKit.setStudioAction("gamepad", arg)`: `force on|off`, `state`, `back`, `rail`, `tiles`, `bar`, `press <KeyCodeName>` (runs the bound mode action under the same gates). Every reply: `{ ok, gamepad, held, owner, selected, area ("window"|"tray"|"rail"|"tiles"|"bar"|nil), reticle, ran? }`.
4. **StockingMode**: bar frame gets attributes `GamepadFocus = false`, `GamepadBar = true`. On start `bindMode("Stocking", {R2 place, R1 rotate, Y nextSize, L1 toggleRow, L2 toggleStore, DPadLeft gap -1, DPadRight gap +1}, true)`; call unbind in `exit()`. RenderStepped aim (line ~920): gamepad → `GamepadNav.aimRay()`, else the mouse ray. `hint()`: gamepad → `localizedFormat("stockingHintGamepad", GamepadNav.keyText(Enum.KeyCode.ButtonR2))` before the touch check.
5. **BreakAreaMode**: same attributes; `bindMode("BreakArea", {R2 place, R1 rotate}, true)`, unbind in `exit`; aim (line ~486) uses `aimRay()` on gamepad; line 216 valid text uses `breakAreaHintGamepad` on gamepad.
6. **DecorPlaceMode**: same attributes; only when `pointer == false`: `bindMode("DecorPlace", {R2 place, R1 turn}, false)` (ghost stays in front of the character), unbind in `exit`.
7. **LayoutMode**: bar attributes; `update()` also requires `not GamepadNav.isGamepad()` and reruns on PreferredInput change. Keep the existing addActionTile needle unchanged.
8. **PlotPicker**: its card gets `GamepadFocus = false` (no `GamepadBar`).
9. Docs: TEST_PLAN bullet (tests, GP1–GP4); DECISION_LOG entry "Gamepad support (CM2-GAMEPAD)" (key map, Out of scope).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| GamepadFocus_Test | 8 tests | pickEntry: top-left by ROW_PX rows; skips close unless only close; empty nil. topWindow order. backAction four cases. shortcutAllowed gates. ModeKeys unique per mode, none Forbidden, valid KeyCode names. isGamepad forced/Touch |
| run.luau block "client > gamepad nav (CM2-GAMEPAD)" | needles | GamepadNav: `SelectionGroup`, `SelectionBehaviorUp`, `GuiService.SelectedObject`, `"PreferredInput"`, `setStudioAction("gamepad"`; Stocking/BreakArea/DecorPlace: `GamepadNav.bindMode(`; UiController: `GamepadNav.start()` |

## Playtest (Studio, via playtester, queued)
No runner step (client-side focus; 104 stays free). After smoke, via `StudioUiHook:Invoke("gamepad", ...)`:
1. GP1: `force on`; `openmanager Supplier`, 1 s → `area` "window", `owner` the Lot Manager frame, `selected` not nil. `back` → `held` nil, `selected` nil.
2. GP2: `rail` → `area` "rail"; `back` → `selected` nil. `tiles` → `area` "tiles"; `back` → nil.
3. GP3: `force on`; near a bay with trees (smoke save), client `InputHoldBegin/End` on its `StockBay` prompt → `reticle` true; `press ButtonR1` → `ran`; `bar` → "bar"; `back` → `selected` nil, `held` set; `back` → `held` nil.
4. GP4: `force off` → `gamepad` false, `selected` nil; `probe` at 1920x1080 with `force on` → 0 problems.
Owner PC later, real controller: R2 places, L1 row, B leaves.

## Acceptance
- `lune run tools/check.luau` PASS; tests = branch baseline (first run) + 9.
- Goal behaviour holds; no server file changes.

## Out of scope
Layout mode on gamepad (R6; tile hidden, prompt pick-up works); Back inside a window (closes it whole); TV-safe area/`ViewportDisplaySize`; console chat; PlotPicker hint. Follow-up: CM2-GAMEPAD2 (layout cursor).

## Amendment 2026-12-05 (after merging main 09b950f)
Tier stays M. Ruling: option (a), the Stocking/BreakArea pattern (centre reticle). Replaces step 6; extends steps 3 and 5.
- A1 **DecorPlaceMode**: bindMode third argument `true`; comment "CM2-GAMEPAD: the centre reticle aims". RenderStepped: new branch between the drag branch and the mouse branch: `elseif not current.pointer and GamepadNav.isGamepad() then aimAt(current, GamepadNav.aimRay(), false)`. The mouse branch, `holdMouse`, `hoverMoves` and start-time `follow` stay unchanged (a gamepad uses the same hover rule: a red spot keeps a held green spot; off the lot the last spot holds).
- A2 **BreakAreaMode** (line ~501): `and not PlaceGhost.mouseOverGui(current.bar)` becomes `and (GamepadNav.isGamepad() or not PlaceGhost.mouseOverGui(current.bar))`. Stocking needs nothing.
- A3 **Tiles under a light panel**: `GamepadFocus.ShortcutState` gets `heldLight: boolean?`; Tiles rule becomes `(state.held == nil or state.heldLight == true) and state.tilesShown`; Rail and Bar unchanged. GamepadNav requires `Shared.ModalCoordinator`; `shortcutState()` sets `heldLight = held ~= nil and ModalCoordinator.Light[held] == true`; `updateGui()` shows TilesHint when `gamepad and playerSelection() == nil and ModalCoordinator.tilesShown(UiKit.heldModal())` (RailHint unchanged). B with a tile selected under a light panel closes the panel (existing `backAction`), accepted.
- Tests: in "shortcutAllowed gates the D-pad shortcuts" add `allowed("DPadDown", { held = "Quests", heldLight = true })` → true and `allowed("DPadLeft", { held = "Quests", heldLight = true })` → false. run.luau block "client > gamepad nav": add `has("src/client/DecorPlaceMode.lua", { "GamepadNav.aimRay()" })`. No new test; expected count stays **1612**.
- Docs: TEST_PLAN bullet names GP3b and the light-panel tiles rule.

### Studio (replaces GP1–GP4)
1. GP1, GP2 as above. GP2b: `openmanager Supplier` (LotManager is light) → `tiles` → `area` "tiles"; `back` → `held` nil.
2. GP3 as above (stocking). Then BreakArea: `force on`, mouse moved over its bar (`user_mouse_input`), open it, walk 6 studs → pointer moves (reticle aim not blocked).
3. GP3b decor: StudioTestHook `decorGate {open = true}`, `decorCrate {itemId = "MarketSnowyBench", count = 3}`; `force on`; Decorate tile, crate Place → `gamepad state` `reticle` true; `decorplace state` x/z; walk/turn the character 6 studs → x/z change; `press ButtonR1` → `yaw` +45; `press ButtonR2` on a valid spot → crate 2, a new `Decor_*`. Pick-up prompt on it (move) → `reticle` true, R2 places. `force off`: DECORPLACE Playtest 2 and BARPATH hold check unchanged.
4. Hints: `force on`, no modal, no selection, 1920x1080 and 1564x730: RailHint/TilesHint visible; each hint's bottom = its frame's top − 4 px (±1), left = frame left; neither covers a rail or tile button. With Quests open: TilesHint visible, RailHint hidden.
5. GP4 as above.
Acceptance adds: decor ghost follows the reticle on gamepad; mouse decor behaviour unchanged; check PASS at 1612.

## Amendment 2 (2026-12-05, Studio run at 69169eb)
Tier M. Ruling: a light-panel selection does not block Tiles/TilesHint; hint on the visible tiles; LayoutTile on a mode signal.
- B1 **GamepadFocus**: `ShortcutState` gets `selectedInLight: boolean?`. `shortcutAllowed`: `textBox` → false first; Tiles → `tilesShown and (held == nil or heldLight == true) and (not selected or (heldLight == true and selectedInLight == true))`; then `selected` → false; Bar/Rail unchanged.
- B2 **GamepadNav** local `selectionInLight(): boolean` = held ~= nil, `ModalCoordinator.Light[held]`, `ownerKind == "window"`, and the selection is `inGroup` of `owner`. `shortcutState()` sets `selectedInLight = selectionInLight()`. `updateGui()` TilesHint condition: `gamepad and ModalCoordinator.tilesShown(held) and (playerSelection() == nil or selectionInLight())`.
- B3 **Real pad edge jump**: GUI navigation sets `processed` on the D-pad; in `InputBegan`, when `processed` and the key is `Shortcuts.Tiles` and `isGamepad()` and `selectionInLight()`: on `RunService.Heartbeat:Once` run `runShortcut(key)` only if `os.clock() - selectionChangedAt >= EDGE_SETTLE_S` (local `EDGE_SETTLE_S = 0.1`; `selectionChangedAt` = `os.clock()` on each `GuiService.SelectedObject` change, start 0).
- B4 **Hint anchor**: `UiKit.actionTilesRect(): (Vector2?, Vector2?)` = min AbsolutePosition and max corner over `actionTiles` whose button is `Visible` (nil when none). `placeHint(hint, topLeft: Vector2?, visible)`: rail passes `hud.rail.AbsolutePosition` when shown; tiles pass the rect's min when `hud.tiles` is shown. Formula unchanged.
- B5 **LayoutTile**: `GamepadNav.onModeChanged(listener: () -> ())` (listener list); fired by `force` and on PreferredInput change. LayoutMode `update` connects to it instead of the PreferredInput signal.
- Tests: in "shortcutAllowed gates the D-pad shortcuts" add: `DPadDown {held="LotManager", heldLight=true, selected=true, selectedInLight=true}` → true; same without `selectedInLight` → false; `DPadLeft` same state → false; `DPadDown {selected=true, selectedInLight=true}` → false. run.luau "client > gamepad nav" adds `has("src/client/GamepadNav.lua", {"actionTilesRect", "onModeChanged", "selectionInLight"})` and `has("src/client/LayoutMode.lua", {"GamepadNav.onModeChanged("})`. No new test: **1612**.

### Studio re-test (smoke run + only these, 1564x730)
1. GP2b: `force on`; `openmanager Supplier`, 1 s → `tiles` → ok, `area` "tiles"; `back` → `held` nil.
2. Quests: `force on`, open Quests → TilesHint visible, RailHint hidden.
3. Hint position, no modal: TilesHint left = first visible tile left ±1 (750 on a gamepad: DecorateTile; 712 is LayoutTile, hidden on a gamepad, so the earlier expectation 712 was wrong), bottom = tiles top − 4 ±1 (586); RailHint unchanged (left 18, bottom 180).
4. LayoutTile: company ready, `force on` → `LayoutTile.Visible` false; `force off` → true.
Owner live-check, not blockers: 1920x1080 readings; real pad R2/L1/B; D-pad down at the Lot Manager's bottom edge jumps to the tiles, mid-panel it only moves.
