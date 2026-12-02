# CM2-SPAWNc — Join flow: no dead ends in a save panel without a hold

Written by: `planner` (Opus 5.5). Everything below is decided; if something is missing, the implementer stops and reports.

## Goal
From every save panel, a tap on Start, New save then Start, Back or Join friend either plays or leaves the player on a visible screen with a readable reason and a way on. No server change.

## Source of truth
Backlog CM2-SPAWNc (a)-(e); PROGRESS "CM2-SPAWNb" (1), (2); PRODUCT_SPEC "Join flow"; `docs/plans/CM2-SPAWNb.md` steps 3, 4, A1.1, A1.3 (changed where stated).
Code fact (`80cfbf1`): `SaveSlotJoin:_start` returns `NoHold` only with no hold, a save that needs a lot and a free lot; with none free it returns `NoFreePlot`/`NoFreePlotTeleporting` (readable keys already).

## Implementer tier
Tier: M. Reason: client join state machine across SavePanel, SavePicker and a pure route module; no save, hold, lock, money or remote change.

## Skill checks
- collaboration-mode: done means verified (check PASS, S1-S6 PASS or precisely BLOCKED).
- gui: every refusal shows on the visible screen; Back on every panel; two opens leave one `Panel` (no leak); the server still refuses, not the tap.
- localization: new text only through `Localization.lua` keys, en and de; error ≤ 8 words.
- luau-patterns: the route decision is a plain pure function (no state); the Studio hook exists only when `RunService:IsStudio()`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/JoinRoute.lua` | New | Pure route after a refused Save.Start |
| `src/shared/Localization.lua` | Change | `saveErrorNoHold` en/de, `SaveErrorKeys.NoHold` |
| `src/client/SavePanel.lua` | Change | NeedLot route, `onNeedLot` callback, Back on every panel |
| `src/client/SavePicker.client.lua` | Change | NeedLot to lot picker with preselect; Join friend keeps the panel; Studio hook |
| `tests/studio/Cases/JoinRoute_Test.lua` | New | 3 tests |
| `tests/headless/run.luau` | Change | module map `JoinRoute = "src/shared/JoinRoute.lua"` (alphabetical, after `Inventory`) |

## Data and config
No config, schema or remote change. Strings:
- en `saveErrorNoHold = "Pick a lot first."`
- de `saveErrorNoHold = "Wähle zuerst einen Platz."`
- `Localization.SaveErrorKeys`: after `PlotTaken`, add `-- Join from the air without a held lot (CM2-SPAWNc).` then `NoHold = "saveErrorNoHold",`.

## Steps
1. **Localization**: the strings above (existing tests cover mapping and the 8-word limit).
2. **JoinRoute.lua** (`--!strict`, header comment: "Route after a refused Save.Start in the save panel (CM2-SPAWNc); pure, no Roblox API."):
   - `export type StartRoute = "Teleport" | "Lost" | "NeedLot" | "Rehold" | "Error"`
   - `function JoinRoute.afterStartFailure(code: unknown, holding: boolean, reheld: boolean): StartRoute`, rules in this order:
     1. `"SaveInUseElsewhere"` → `"Teleport"`
     2. `"PlotTaken"` → `"Lost"`
     3. not `holding`: `"NoHold"` → `"NeedLot"`, any other code → `"Error"`
     4. `holding` and `reheld` → `"Error"`
     5. otherwise → `"Rehold"`
3. **SavePanel.lua**:
   - `Callbacks` gets `onNeedLot: (saveId: string?) -> ()`.
   - In `startSave`, replace the code checks inside the loop with `local route = JoinRoute.afterStartFailure(code, SavePanel.holding(), reheld)`:
     - `Teleport`: the existing `SaveInUseElsewhere` block, unchanged.
     - `Lost`: `lost(current)`; return.
     - `NeedLot`: `SavePanel.close()`; `current.callbacks.onNeedLot(saveId)`; return.
     - `Error`: `break`.
     - `Rehold`: the existing re-hold block, unchanged (including `if code ~= "NoHold" then break end` and the second Start).
   - The code after the loop stays.
   - Back is shown on every panel: delete `canGoBack`, render sets `ui.back.Visible = true`, and the Back handler checks `idle() ~= current` only. In the handler, `request("Save.Release", {})` only `if SavePanel.holding()`; then `close()` and `onBack()` as today.
   - Require `JoinRoute` from `Shared`; header lines 3-4: "Without a hold a Start that needs a lot sends the player to the lot picker; Back always returns to it (CM2-SPAWNc)."
4. **SavePicker.client.lua**:
   - Add `local needLotSaveId: string? = nil` next to `joinPicking`. Comment: "the save the player tried to start without a lot; preselected after the next Pick".
   - `panelCallbacks.onNeedLot = function(saveId: string?) needLotSaveId = saveId; openJoinPicker() end`.
   - `onHeld`: `local preferSaveId = needLotSaveId or player:GetAttribute("PlotPickSaveId")` is used in both branches (`openListPanel(true, preferSaveId)` and `SavePanel.open(holdData, panelCallbacks, { preferSaveId = preferSaveId })`).
   - `ActiveSaveId` handler, non-nil branch: `needLotSaveId = nil`.
   - `joinByCode`, success without a hold: delete `SavePanel.close()`; the open panel then shows `play`'s refusals via `setStatus`. The rest stays.
   - `play`, `pick == true` branch: `SavePanel.close()` before `close()`; the switch picker's `onBack`/`onFailed` open the save picker as today.
   - **Studio hook** at the end of the file, only `if RunService:IsStudio() then` (add `local RunService = game:GetService("RunService")` at the top). Create a BindableFunction `StudioJoinHook` and parent it to `player` last. `OnInvoke(action: string, arg: any)`:
     - `"listPanel"`, `arg = { elsewhere: boolean?, preferSaveId: string? }`:
       - `ActiveSaveId ~= nil` → `{ ok = false, error = "Playing" }`.
       - Else: if `SavePanel.holding()`, `request("Save.Release", {})`; `endJoinPicking()`; `SavePanel.close()`; `JoinPad.close()`; `PlotPicker.frame(nil)`; `openListPanel(arg.elsewhere == true, arg.preferSaveId)`.
       - Return `{ ok = SavePanel.isOpen(), error = if SavePanel.isOpen() then nil else "NotOpened" }`.
     - `"state"` → `{ ok = true, panelOpen = SavePanel.isOpen(), holding = SavePanel.holding(), lotPicker = PlotPicker.isOpen(), savePicker = picker.Visible, pad = JoinPad.isOpen() }`.
     - Other → `{ ok = false, error = "UnknownAction" }`.
5. No other change (`joinFlow`, `openListPanel`, PlotPicker, server).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| JoinRoute_Test | a start without a held lot goes to the lot picker on NoHold | `("NoHold", false, false)` → NeedLot; `("InternalError", false, false)` → Error; `("SaveInUseElsewhere", false, false)` → Teleport; `(nil, false, false)` → Error |
| JoinRoute_Test | a start with a held lot holds it again once | `("NoHold", true, false)` → Rehold; `("InternalError", true, false)` → Rehold; `("NoHold", true, true)` → Error; `("PlotTaken", true, false)` → Lost; `("SaveInUseElsewhere", true, true)` → Teleport |
| JoinRoute_Test | NoHold has its own readable text | `Localization.saveErrorKey("NoHold") == "saveErrorNoHold"`, ≠ `"saveErrorUnknown"`; the en and de strings exist |
Count: 979 (`80cfbf1`) + 3 = **982/982** (else baseline + 3).

## Playtest (Studio, via playtester)
Studio now (join flow, RC8 gate): the smoke run, then by hand in Play Solo. `G` = PlayerGui, `H` = `LocalPlayer.StudioUiHook`, `J` = `LocalPlayer.StudioJoinHook`, `T` = server `StudioTestHook`, `P` = `G.SavePanelUI.Panel`.
Setup: the test player owns Solo save `A` and Duo save `D`; create them in the panel if missing. Before each step, `T:Invoke("leaveSave", {userId})` if `ActiveSaveId` is set.
- **S1 Open panel without a hold (closes the CM2-SPAWNb queue item, desktop):**
  1. `J:Invoke("listPanel", {})` → `ok`. `P` is visible with `P.Bottom.Back` visible.
  2. `H:Invoke("probe", "SavePanelUI")` → 0 problems and checked > 0. Take a screenshot.
  3. Repeat with `{ elsewhere = true }`: probe 0 problems.
  4. `listPanel` twice in a row leaves one `Panel` under `G.SavePanelUI`.
- **S2 (a) Start without a hold:**
  1. `J:Invoke("listPanel", {})`, then press Start on `Card_<A>` → within 3 s `J:Invoke("state")` reads `panelOpen` false and `lotPicker` true. No toast; the unknown-error text never shows.
  2. Pick → the panel opens with `Card_<A>` `KitSelected == true` (tab Solo).
  3. Start → `ActiveSaveId == A`, and the root is within 6 studs of that plot's `EntranceSpawn`.
- **S3 (a) New save without a hold:**
  1. `listPanel`, tab Duo, `NewSave` → a new card `N`.
  2. Start on `N` → lot picker; Pick → `Card_<N>` selected.
  3. Clean up: Trash, then Delete `N` → the card is gone.
  4. Back → lot picker; server `Save.Lots` shows every lot free of my hold.
- **S4 (b) JoinSaveId panel:** `J:Invoke("listPanel", { preferSaveId = A })` → `Card_<A>` selected, Back visible. Press Back → `lotPicker` true, `panelOpen` false.
- **S5 (c) Join friend without a hold, refused:**
  1. `T:Invoke("lockSave", {userId, saveId = D})`, then `listPanel`, `JoinFriend`, and enter D's invite code (as in J11) → the pad closes and the switch lot picker is visible (`panelOpen` false).
  2. Pick → `SessionLocked`: `state.savePicker` true, and `PickerStatus` reads "Save open on another server. Try again soon."
  3. If Save.Join refuses instead, the pad shows the reason: PASS, record the code.
  4. `T:Invoke("unlockSave", {userId, saveId = D})`.
- **S6 Regression with a hold (J10):** Pick lot `P0` → panel; server `Save.Release` for me; Start → `PlotId == P0`, no error.
- BLOCKED per design, to the CM2-RC8 owner live checks: no lot free (6 lots, one player), a real `JoinSaveId` session ending before Start, a `Save.Plots` refusal, two clients; J7 phone (PC-14).

## Acceptance
- `lune run tools/check.luau` PASS, tests 982/982 (see Tests).
- Backlog (a)-(e): S1-S6 PASS; the BLOCKED items are listed precisely in PROGRESS.
- CM2-SPAWNb queue item: open-panel probe done by S1; only J7 phone stays (PC-14).
- `git diff --stat` shows only the files in the table (no server file).

## Out of scope
Server changes; auto-holding a lot from the panel (the player picks, rule 3); teleport for a joined save live elsewhere (panel shows `saveErrorElsewhere`); phone layout.

## Amendment A1 (playtest FAIL S2.1, 2026-12-01)
Finding from code: the generic text (`saveErrorUnknown`) means `startSave` hit route `Error` with a code missing from `SaveErrorKeys`; `NoHold` is mapped and a `live` panel has `holding() == false`, so the code was not `NoHold`. `SaveSlotJoin:_start` returns `NoHold` for this case; unmapped codes on this path are `AlreadyPlaying` (server `_active` set without `ActiveSaveId`), validation codes, or client `ConnectionError`. The press runs inside `pcall` (StudioUiHook), so a client error leaves no console line. The cause needs the real code: A1 records it; no server change yet.

Steps (in addition to steps 1-5):
- **A1.1 SavePanel.lua**: module-level `local lastStart: { code: string?, route: string? } = {}`. In `startSave`: on `response == nil` set `{ route = "NoResponse" }`; on `response.ok` set `{ route = "Ok" }`; right after `route` is computed set `{ code = if type(code) == "string" then code else tostring(code), route = route }`. Add `function SavePanel.lastStart(): { code: string?, route: string? } return table.clone(lastStart) end` before `return SavePanel`.
- **A1.2 SavePicker hook**: `"state"` adds `startCode` and `startRoute` from `SavePanel.lastStart()`. `"listPanel"`: after the `Playing` check, `if picker.Visible then close() end` (the save picker blocks `openListPanel`; this was the `NotOpened` after the smoke run).
- No new tests; count stays 982/982.

Re-run playtest (replaces S2, S3, S5 above where stated; fresh Play first):
- **Smoke** run, then stop and start Play again (fresh session).
- **S1 quick**: `listPanel {}` → `ok`, `P.Bottom.Back` visible, probe 0 problems.
- **S2**: as S2.1-S2.3. After the Start press read `J:Invoke("state")` and record `startCode`/`startRoute`, plus any server Output line. PASS needs `startRoute == "NeedLot"`. If it reads anything else: FAIL with the code (the planner amends: a client code gets a client fix; a server-side cause such as `AlreadyPlaying` means ESCALATE TIER L).
- **S3**: as written (depends on S2).
- **S5 setup (invite code)**: `T:Invoke("saveAction", { userId, action = "Save.Play", payload = { saveId = D } })` → ok; `T:Invoke("saveAction", { userId, action = "Save.Team", payload = {} })` → record `data.inviteCode` (if nil: `action = "Save.RegenerateCode"`, read `data.inviteCode`); `T:Invoke("leaveSave", { userId })`. Then S5.1-S5.4 with that code.
- Precondition for every `listPanel`: if it returns `NotOpened`, read `state` (`savePicker`) and record it; after A1.2 it must not happen.

Acceptance (adds): S2 records `startRoute == "NeedLot"`; `listPanel` never returns `NotOpened`; `git diff --stat` still lists only the files table.
