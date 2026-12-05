# CM2-LAYOUTFIX — Layout tile, real-click selection, camera return; L key removed

Written by `planner-high` 2026-12-04. Implemented by `implementer-opus`. RC10 scope (freeze Sun 2026-12-06 ~12:00 CET). All decided; on a gap or on a diagnosis result this plan does not cover, the implementer stops and reports (planner amends).

## Goal
A real mouse click (or tap) on the Layout tile opens layout mode; a real click on a decoration or the Cocoa Machine starts its move and a held drag moves it; leaving always returns the normal camera. The L key no longer opens or closes layout mode.

## Source of truth
Owner playtest feedback 2026-12-04 ~16:35 and the decision in DECISION_LOG "2026-12-04 — owner: layout mode by the tile only" (items a-d). Plans `CM2-32-33a.md` (+ Amendments), `CM2-LAYOUTCAM.md` (C1-C4 stay binding), `CM2-NOLAYOUT.md`. Backlog entry CM2-LAYOUTFIX.

## Implementer tier
Tier: L. Reason: bug whose cause is not yet confirmed (reproduce with real input first); client input only, no save, money or remote.

## Skill checks
- input: gameplay listeners filter `gameProcessedEvent`; a click that starts on a GUI never picks the world.
- input: cancel is not release: every exit path (Done, claim, died, character, company, save, plot, failed move start) restores camera and controls (LAYOUTCAM C4).
- input: no hard-coded key hint for Layout (the tile shows no key cap after the change).
- gui: an invisible full-screen container must not sink world clicks (Active false); its buttons must stay clickable (no `Interactable = false` on an ancestor of a button).
- gui: open/close 10 times keeps one `LayoutModeUI` and one `DecorPlaceUI` at most (no leaked connections).
- luau: `--!strict` kept; no new global state outside the module tables.
- localization: no new player text.

## Diagnosis (likely causes, from the code at 783597b)
| Symptom | Likely cause | Evidence |
|---|---|---|
| (c) tile click does nothing | `UiKit.ensureRail` sets `actions.Interactable = false` on the `HudRailUI/ActionTiles` frame (UiKit.lua ~3647). `Interactable = false` makes the frame **and its descendants** non-interactable: the Layout and Decorate tiles and their `TapAreas` never fire `Activated`. Every Studio check used the `press` hook, which calls the handlers directly (UiKit ~2798), so it never saw this. | strong |
| (a) nothing moves | A click on a decor runs `pick` on `InputBegan`, then `move` → `close("move")` → `DecorPlaceMode.startMove(..., pointer=true)`. The pointer listeners are connected inside that same `InputBegan` dispatch, so the press that picked is not tracked: the ghost sits still on its spot and moves only after a **second** press-and-drag. To the player: "nothing can be moved". | medium; diagnosis confirms |
| (a) alt. | The click reaches `InputBegan` with `processed = true` (a GUI under the pointer), so `pick` never runs. | to rule out in D2 |
| (b) view stays | Not found in code (LayoutCamera table paths look balanced). Probably a consequence: with the tile dead and picks not moving, the player was left in the overhead view with only Done or L as exits. | weak; D3 decides |

## Files
| File | Change |
|---|---|
| `src/client/UiKit.lua` | F1: drop `actions.Interactable = false` in `ensureRail` |
| `src/client/LayoutMode.lua` | F2 L and Q removed, tile without key; F3 press carry; F4 Studio probe |
| `src/client/DecorPlaceMode.lua` | F3: `startMove`/`begin` take the press |
| `tests/headless/run.luau` | 32/33a block needles updated; new block (+1) |
| `docs/TEST_PLAN.md` | the Layout lines (112, 113): L items out, real-click steps in |

No server, GameConfig, Localization or schema change. Not touched: `StockingMode.client.lua` (its own L = toggle row stays), `BreakAreaMode.lua`, `DecorCratePanel.lua` (B key and Decorate tile unchanged; F1 makes its tile clickable too).

## Steps
**D. Diagnosis first, on unchanged `main` (Studio, real input).** Setup: 92c hold (`runPlaytest {mode="full", only={"92c"}}` with `ServerStorage.PlaytestHoldLayout = true`), then `StudioUiHook:Invoke("layout", "settle")`. Hooks only **read** state: `StudioUiHook:Invoke("layout", "state")` (any unknown arg returns the state table). Input only through Studio MCP `user_mouse_input` at the element's centre (`AbsolutePosition + AbsoluteSize/2`, plus the GUI inset from `GuiService:GetGuiInset()` if the tool takes screen coordinates). Record each result in PROGRESS.
- D1 (c): left click on `HudRailUI/ActionTiles/LayoutTile` → read `open`. Expect `false` (cause confirmed). Also read `LayoutTile.Interactable`, `ActionTiles.Interactable` and `LayoutTile` `GuiState`.
- D2 (a): press L once (the only way in on unchanged main) → `open` true, `camera` Overhead after 0.8 s. Left click on decor A's screen point (`camera:WorldToViewportPoint(Decor_<A> pivot)`) → read `modal`, `ghost`. Expected with the medium cause: `modal` DecorPlace, `ghost` at A's spot; then a press-drag of 120 px → `ghost.x/z` changed. If `modal` stays Layout and `selected` false, the click was game-processed or the ray missed: stop and report (cause (a) alt., outside this plan).
- D3 (b): from the D2 state click `DecorPlaceUI/DecorPlaceBar/CancelButton`, then `LayoutModeUI/LayoutBar/DoneButton` (real clicks) → 0.8 s → `camera` Idle, `cameraType` Custom, `moveOff` false. Repeat with L to leave. If any path ends not Idle/Custom: stop and report the exact sequence (planner amends with an F5).
- D results "as expected" → implement F1-F4. Any other result → stop before F1, report.

**F1. UiKit.lua `ensureRail`:** delete the line `actions.Interactable = false`. Keep `actions.Active = false` and `BackgroundTransparency = 1` (the frame does not sink world clicks). Update its comment: buttons inside must stay interactable.

**F2. LayoutMode.lua, L and Q removed (owner decision d):**
- `bind`: `tile = UiKit.addActionTile("LayoutTile", "layoutTile", 10, "layout")` (no key: no key cap).
- Delete the whole bind-level `UserInputService.InputBegan` block for `Enum.KeyCode.L`.
- `open`: in the keyboard branch delete the `Q → close("keyQ")` case; keep `R → turn(current)`.
- `toggle` unchanged (the tile and the hook call it; the tile is hidden while a modal is held, so in layout mode Done closes).
- Header comment: "the Layout tile opens a modal bar ... Done leaves" (no L, no Q). Comments on `toggle` and the bind block: drop "L".
- `DecorPlaceMode` Q (cancel a ghost, reason `keyQ`) stays: it cancels a move, layout reopens as today.

**F3. Press carry (the picking press drives the ghost):**
- DecorPlaceMode: `begin(itemId, request, refresh, moving, onExit, pointer: boolean, press: InputObject?): boolean`; `DecorPlaceMode.startMove(entry, request, refresh, onExit, pointer: boolean?, press: InputObject?): boolean` passes `press`. `DecorPlaceMode.start` passes `nil`.
- In `begin`, right after the three pointer listeners are connected (inside `if pointer then`): if `press ~= nil` and `press.UserInputType == Enum.UserInputType.MouseButton1` and `press.UserInputState == Enum.UserInputState.Begin or press.UserInputState == Enum.UserInputState.Change`, then `current.dragInput = press` and `current.aim = Vector2.new(press.Position.X, press.Position.Y)`. The existing `InputChanged` (MouseMovement) and `InputEnded` (`input == dragInput`) handlers then drive and end it.
- LayoutMode: `pick(current, ray, press: InputObject?)`, `choose(current, placementId, press: InputObject?)`, `move(current, press: InputObject?)` thread it to `startMove(..., true, press)`. Mouse `InputBegan` path passes `input`; touch tap path (`InputEnded`) and the hooks `pick`/`select` pass `nil` (touch keeps tap-then-drag; a tap's finger is already up).
- Header comment line (LAYOUTCAM): "a click on a decoration starts its move ghost and a held drag moves it at once".

**F4. Studio probe (read-only, Studio only):** in `bind`, `if RunService:IsStudio() then` connect one `UserInputService.InputBegan` listener that stores the last `MouseButton1` or `Touch` press as `lastPress = {x, y, processed}` (x, y rounded to integers) and count real tile activations: `tile.Activated` → `tileClicks += 1` (a separate connection, not via `onActivated`, so `press` hook calls do not count). The `layout` state table adds `lastPress = lastPress or false` and `tileClicks`. Add `local RunService = game:GetService("RunService")`.

**F5.** Only by planner amendment after D3 (none planned).

## Tests (headless)
| Case | Test | Asserts |
|---|---|---|
| run.luau 32/33a block | rename label to "client > Layout tile (CM2-32/33a)" | needle 1 becomes `'addActionTile("LayoutTile", "layoutTile", 10, "layout")'`; remove needle `"input.KeyCode ~= Enum.KeyCode.L"`; others unchanged |
| run.luau new block after LAYOUTCAM | "client > layout by tile only, press carry (CM2-LAYOUTFIX)" | LayoutMode lacks `Enum.KeyCode.L` and `close("keyQ")`, has `tileClicks` and `lastPress`; UiKit lacks `actions.Interactable = false`; DecorPlaceMode has `press: InputObject?` and `UserInputState.Begin`; StockingMode still has `Enum.KeyCode.L` (its row toggle) |

Expected `lune run tools/check.luau`: `<baseline>+1` / `<baseline>+1` (baseline = `main` at start).

## Playtest (Studio, via playtester; real input via Studio MCP `user_mouse_input`; hooks only read)
Setup as D; note `zoom` as `zoom0` before opening. Desktop window 1564x730 (or the current viewport; note it). After each step read `layout state`.
1. Real click on `LayoutTile` → `tileClicks` +1, `open` true, `modal` "Layout"; 0.8 s → `camera` Overhead, `cameraType` Scriptable, `corners` true. `lastPress.processed` true (it was on the tile).
2. Press L (Studio MCP key input, if available; else a `UserInputService` check is BLOCKED and step 2 relies on the headless block) → state unchanged (`open` true). Click `DoneButton` → Idle/Custom, `moveOff` false. Press L → `open` false.
3. Open by real click on the tile. Real press on decor A's screen point, drag 120 px towards the lot centre in 10 moves, release → `modal` DecorPlace, `ghost` moved from A's spot (x or z differs by >= 2), `lastPress.processed` false. Real click `PlaceButton` → A's `LotX/LotZ` changed within 5 s if `ghost.valid` was true (else Cancel and repeat towards a free spot from LAYOUTCAM step 2), bar back, Overhead.
4. Same for the Cocoa Machine (machine screen point): press-drag moves its ghost; Cancel → layout bar back, machine unchanged.
5. A real click on a display tree and on the netting machine → `selected` false, `modal` "Layout".
6. Real click `DoneButton` → 0.8 s → `camera` Idle, `cameraType` Custom, `|zoom - zoom0| <= 0.5`, `moveOff` false; walk with W for 1 s → character moves.
7. Exit paths from Overhead, each back to Idle/Custom/`moveOff` false: open by tile then `layout settle`; open, start a move ghost by real click, then `layout settle`; open, then Humanoid Health 0 (after respawn).
8. With layout closed and no modal: real click on the empty sky/ground in the screen middle → `lastPress.processed` false (F1 did not make the action row sink clicks). Real click on `HudRailUI/ActionTiles/DecorateTile` → Decor panel opens (its tile works too); close it.
9. Open/close by tile 10 times → one `LayoutModeUI` at most, `layout state` consistent.
10. `runPlaytest { mode = "full", only = { "92c" } }` PASS and the smoke run PASS.
Phone (666x374 tap on the tile, tap a decor then drag, four corners in view): in the CM2-RC10 owner phone check (8), not here.

## Acceptance
- (a) D1-D3 recorded in PROGRESS with the observed values (cause confirmed or the stop report).
- (b) A real click on the Layout tile opens layout mode (step 1); the L key does nothing for layout (step 2 or headless); the tile has no key cap.
- (c) A real press-drag on a decoration and on the Cocoa Machine moves the ghost; Place! moves the decoration (steps 3-4).
- (d) Every exit returns Idle, Custom camera and controls (steps 6-7).
- (e) Empty-screen clicks stay unprocessed; the Decorate tile works by real click (step 8).
- (f) `lune run tools/check.luau` PASS at `<baseline>+1`; 92c and smoke PASS.

## Out of scope
Gamepad (CM2-GAMEPAD2); HQ moving (32/33b); overhead zoom/rotate/pan; the B key and the stocking L row toggle; phone readings (RC10 check (8)).

## Amendment 1 (planner-high, 2026-12-04; diagnosis on Studio a854a9ef, `main` unchanged)
Results: D1 reproduced (`ActionTiles.Interactable` false, `LayoutTile.GuiState` NonInteractable): F1 confirmed. D3 reproduced: real clicks at the Done centre (987,675) leave layout open (Overhead, `moveOff` true); only L closes. D2 not run (no decor on the lot, no hold).
Done cause, from the code: Done uses `UiKit.onActivated` like every working bar button, sits in its own `LayoutModeUI` (DisplayOrder 20, `Active` bar, no `Interactable = false` ancestor), and nothing in LayoutMode sinks or rebuilds it on a press. No code defect found, so the next step tests three hypotheses with the F4 probe:
- H1 coordinates: `LayoutModeUI.IgnoreGuiInset = false`, so `AbsolutePosition` is measured below the top bar. If the tool takes screen coordinates, the click lands `GetGuiInset().Y` px above Done, onto the world (layout `pick` misses, no effect). D1's tile click had the same offset.
- H2 tool: the synthetic click fires no `Activated` on any button.
- H4 handler: `Activated` fires, but `Effects.play("Click")` throws before `close` runs.

Order (replaces "D results as expected"):
1. **Now, in parallel:** F1 and F4. F4 also stores `guiAt` (names of the top 3 of `PlayerGui:GetGuiObjectsAtPosition(x, y)` at the last press) and `doneClicks` (a separate `DoneButton.Activated` counter, kept in `Mode`, 0 when closed).
2. **D3' (after F4 syncs):** open layout by `layout toggle`. Control: real click on `HudRailUI/Rail/ShopButton` (or another rail button), then close it. Then a real click on Done → read `lastPress`, `guiAt`, `doneClicks`, `open` and F9.
   - `lastPress.y` ≈ Done centre − inset and `guiAt` without DoneButton → H1. Redo the clicks with the inset added to y (`AbsolutePosition + AbsoluteSize/2 + GetGuiInset()`). Every real-click step in D and Playtest uses those coordinates. No code fix for Done.
   - The control button also does not open → H2. Report BLOCKED (tool), no code fix; real clicks go to RC10 live check (8).
   - `doneClicks` > 0 and `open` still true, F9 error from Effects → H4. **F5:** in `UiKit.onActivated` call `pcall(Effects.play, "Click")` instead of `Effects.play("Click")`.
   - Click on Done (`guiAt[1]` DoneButton, `processed` true), `doneClicks` 0, control works → stop and report.
3. **F2 (removing L and Q) only after Done closes layout on a real click** (H1 with corrected coordinates, or after F5). Until then L stays: it is the only exit.
4. **D2 setup:** in the server context `ServerStorage:SetAttribute("PlaytestHoldLayout", true)`, then `runPlaytest {mode = "full", only = {"92c"}}`. Wait for `ServerStorage` attribute `PlaytestLayoutReady` true; the decor id is `PlaytestLayoutA`, the Cocoa Machine id `PlaytestLayoutMachine`. Run D2 (with H1 coordinates when they apply) and, if time allows, Playtest steps 3-5 inside the 180 s hold. Then set `PlaytestLayoutRead` true. A second hold run is allowed for the rest. **F3 after D2:** D2 as expected (ghost still until a second press-drag) → F3 as planned; `modal` stays Layout and `selected` false → stop and report.
Tests: the new headless block also asserts `doneClicks` and `guiAt` in LayoutMode, and `pcall(Effects.play` in UiKit only if F5 is applied. Count stays `<baseline>+1`.

## Amendment 2 (planner-high, 2026-12-04; D2 PASS, H1 confirmed)
Results: D2 PASS (a real click on A opened DecorPlace, a 120 px press-drag moved the ghost z 24 → -3, 92c 16/16). H1 confirmed: `user_mouse_input` adds the 58 px GUI inset. **Rule for every real-click step in this plan:** pass the GUI point itself (`AbsolutePosition + AbsoluteSize/2`, tool y = abs y). Do not add the inset; this replaces the "plus the GUI inset" wording in D and the H1 branch of Amendment 1.
Decisions:
- **F3 dropped.** Tap or click, then press-drag (LAYOUTCAM C2) works with real input. The owner's (a) is most likely an empty lot ("Nothing to move yet"). Remove F3 from Files and Steps, and drop the needles `press: InputObject?` and `UserInputState.Begin` from the new headless block. DecorPlaceMode.lua is no longer touched. Playtest step 3 reads: click A, then press-drag 120 px.
- **Pivot z -51 vs runner (-23, 24): not a defect.** The runner gives lot-local x/z, the pivot is in world coordinates (plot centre plus facing). Compare the `LotX`/`LotZ` attributes, never the pivot.
- **Leftover ghost:** every hold session ends with a real click on CancelButton (or `layout settle`) before `PlaytestLayoutRead`. If `ghost` is still not false after `layout settle`, stop and report (that would be an exit-path bug).
Order now:
1. **D1'' and D3'' on unchanged code** with corrected coordinates: a click on `LayoutTile` (expect `open` false, the F1 cause) and a click on `DoneButton` after `layout toggle` (expect `open` false, then Idle/Custom after 0.8 s). The implementer may start F1 and F4 in parallel.
2. **F5 only if D3'' fails** and F9 shows an Effects error (H4). If D3'' fails without that error, stop and report.
3. **F2 only after D3'' passes** (or after F5 and a passing re-click). Then Playtest steps 1-2 and 5-10 with corrected coordinates.
Headless count stays `<baseline>+1`.

## Amendment 3 (planner-high, 2026-12-04; F1, F2, F4 built, check 1533/1533, Studio PASS except the probe counters)
**Probe cause.** A real tile click hits `LayoutTileTap` (UiKit `addTapArea`), whose `Activated` runs `handlers[tile]` directly, so `tile.Activated` never fires. `doneClicks` lives in `current`: `close("done")` runs from the onActivated handler, clears `current` and disconnects `current.connections`, so the state reads 0. Real `Activated` (and the tap forward) pass `(input, clickCount)`; the `press` hook calls `handler()` with no args.
**F4' (LayoutMode.lua, probe only):**
- Module-level `local doneClicks = 0` beside `tileClicks`. Remove `doneClicks` from the `Mode` type, from the `current` init and the Studio `DoneButton.Activated` block; remove the `tile.Activated:Connect` block (keep the `InputBegan` probe).
- Tile: `UiKit.onActivated(tile, function(input: InputObject?) if input ~= nil then tileClicks += 1 end toggle() end)` replaces `UiKit.onActivated(tile, toggle)`.
- `DoneButton = function(input: InputObject?) if input ~= nil then doneClicks += 1 end close("done") end`. State: `doneClicks = doneClicks`.
**P2 (LayoutCamera.lua, probe only):** `local restoredType: string? = nil`; in `restore` right after `camera.CameraType = keep.cameraType`: `restoredType = keep.cameraType.Name`; where `saved = {...}` is set: `restoredType = nil` (no stale reading); `function LayoutCamera.restoredType(): string? return restoredType end`. LayoutMode state adds `restoredType = LayoutCamera.restoredType() or false`.
Headless (same block, count unchanged): LayoutMode has `restoredType`, lacks `tile.Activated:Connect`.

**Step 7 decision: tool artifact, not a regression, no fix before the freeze.** F1/F2 do not touch `close`, `LayoutCamera` or death handling. `restore` sets the type saved at `enter`; once the MCP reverted Custom to Scriptable after the in-call `layout settle`, the next `enter` saved Scriptable, which explains death and Done ending Scriptable. Hardening `restore` (Custom when the saved type is Scriptable) is not part of this task.

**Dropped:** Playtest steps 4-5 (DecorPlaceMode and `pick` unchanged since F3 was dropped; LAYOUTCAM covers them). Step 2 L key: headless block plus no key cap suffice. Acceptance (c) = step 3 only; (d) = step 6 plus R2-R3.

**Retest (fresh play session, real clicks per Amendment 2; reads in a later call; no execute_luau in the client between opening and the exit):**
- R1: tile click → `tileClicks` 1, `open` true; Done click → `doneClicks` 1, `open` false, `restoredType` Custom.
- R2: tile click; server-context Health 0; after respawn read → `open` false, `camera` Idle, `restoredType` Custom, `moveOff` false.
- R3 (last; it poisons the saved type): tile click; `layout settle` → later read: `camera` Idle, `restoredType` Custom, `moveOff` false (ignore `cameraType`).
- `lune run tools/check.luau` 1533/1533; smoke run PASS.
