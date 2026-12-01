# CM2-UIOPEN — Studio hook that opens the Lot Manager (fix after playtest FAIL)

Base: the uncommitted working-tree implementation (`setStudioAction`, `openmanager`, `usecomputer`, `lotManagerTabId`, test; 985/985). Keep it; only `usecomputer` changes. Everything below is decided; if something is missing, stop and report.

## Goal
Playtests can open the Lot Manager (`openmanager`, already PASS) and drive the computer prompt (`usecomputer`), which must end with the tray open and report whether the engine prompt path or the shared handler opened it.

## Source of truth
Backlog entry CM2-UIOPEN (accept a-d). Playtest 2026-12-01: `usecomputer` within reach returned `ok=true distance 3.05 open=false`, `ComputerTray.Visible` false after 1.5 s; Play client viewport 1x1 (Edit 1564x730).

## Cause (analysis, to be confirmed by the new `shown` field)
Prompt and handler are fine: `HoldDuration` 0, `RequiresLineOfSight` false, `Enabled` true on the client, the handler gates hold. `InputHoldBegin/End` only trigger a prompt the client currently **shows**. The computer prompt was most likely not shown: with a 1x1 client viewport the prompt is not on screen, or another `E` prompt near the HQ (stock, checkout, like) wins the default `Exclusivity` OnePerButton. Then the engine drops the hold silently, so `PromptTriggered` never fires. It also explains key E failing in the LMb run. The engine path cannot be forced from a script, so the action falls back to the same handler function `PromptTriggered` calls, and reports which path ran.

## Implementer tier
Tier: S. Reason: one Studio-only client hook function plus a refactor of one local handler; no gameplay, save, money or remote change.

## Skill checks
- Studio-only: `setStudioAction` registers only under `RunService:IsStudio()` (already so); nothing new runs in a live server.
- No new player text (diagnostic fields are not shown to players); no new remotes.
- `--!strict` stays clean.
- Done means verified: playtest records `path`, `shown`, viewport.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/client/LotComputer.client.lua` | Change | named handler, shown-prompt tracking, `usecomputer` with fallback |

## Steps (all in `LotComputer.client.lua`)
1. Move the body of the `PromptTriggered` connection into `local function onPromptTriggered(prompt: ProximityPrompt, triggeredBy: Player)` (same gates, same body), add `triggerCount += 1` as its first line after the gates pass (module local `local triggerCount = 0`), and connect with `ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)`. Player behaviour is unchanged.
2. Track shown prompts: module local `local shown: { [ProximityPrompt]: boolean } = {}`; `ProximityPromptService.PromptShown:Connect(function(p) shown[p] = true end)` and `PromptHidden:Connect(function(p) shown[p] = nil end)`. Place these before the Studio action.
3. Rewrite the tail of `usecomputer` (prompt choice, `NoCharacter`, `NoPrompt`, `TooFar` stay as they are) after the `TooFar` check:
   - `local wasShown = shown[best] == true`
   - `local otherShown: string? = nil`: the `Name` of the first prompt in `shown` that is not `best`, has `KeyboardKeyCode == best.KeyboardKeyCode` and is a descendant of workspace (else nil).
   - `local before = triggerCount`; `best:InputHoldBegin()`; poll `task.wait(0.05)` until `triggerCount ~= before` or `best.HoldDuration + 0.5` s passed; `best:InputHoldEnd()`.
   - `local path = "engine"`; if `triggerCount == before` then `path = "handler"`; `onPromptTriggered(best, player)`.
   - `local camera = workspace.CurrentCamera`; `local viewport = if camera then string.format("%dx%d", camera.ViewportSize.X, camera.ViewportSize.Y) else "none"`.
   - `local open = UiKit.isComputerOpen()`; return `{ ok = open, errorCode = if open then nil else "NotOpened", distance = bestDistance, shown = wasShown, otherShown = otherShown, path = path, viewport = viewport, open = open }`.
4. Comment above the action: real hold first, then the `PromptTriggered` handler when the engine does not trigger an unshown prompt (playtest 2026-12-01).
5. No other file changes; `UiKit` `studioHook` already routes `usecomputer`.

## Tests (headless)
None new (engine-bound client script). Count stays 985/985.

## Playtest (Studio, via playtester; smoke run plus these)
0. On the client read `workspace.CurrentCamera.ViewportSize` first and report it. If it reads 1x1 (seen 2026-12-01), record it; the Lot Manager then lays out stacked, which is not a layout failure of this task.
1. Route to a running save (ActiveSaveId set, a `PlotId`, `CompanyReady`) as before.
2. `usecomputer` far from the HQ → `ok=false errorCode=TooFar` with a distance (regression).
3. Walk to the HQ `ComputerSpot` (within 3-5 studs), `usecomputer` → `ok=true`, `open=true`, `HudRailUI.ComputerTray.Visible == true`; record `path`, `shown`, `otherShown`, `viewport`. `path="engine"` or `"handler"` both PASS; `path="handler"` with `shown=false` confirms the cause above, record it in PROGRESS.
4. Walk more than InteractDistance + 4 studs away → the tray closes within 1 s (the `watch` from the handler runs on both paths).
5. `openmanager` (empty), `openmanager pricing`, `openmanager nope` (`UnknownTab`) → as in the first run (regression).
6. Then LMb steps 1-4 (`docs/plans/CM2-UIREF-LMb.md`) open the manager with `openmanager`.

## Acceptance
- `lune run tools/check.luau` PASS, 985/985.
- Backlog a-d: `openmanager` opens tray and manager on a tab, error codes `NoSave`/`NoLot`/`UnknownTab`; `usecomputer` tries the real prompt hold and opens the tray through the same handler, reporting the path; both absent in a live server.
- Playtest steps 0-5 PASS with the recorded fields.

## Out of scope
Making key E show the prompt on a 1x1 viewport; changing `Exclusivity` or other E prompts (follow-up only if step 3 reports `shown=true` with `path="handler"`, a different cause); the LMb/LMc/phone steps.
