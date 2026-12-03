# CM2-SPAWNPOP — Spawn pop-ups open 5 s later

Pipeline `cm2-task` (planner, implementer, playtester, reviewer). Everything below is decided; if something is missing, stop and report.

## Goal
After the player spawns into a save, every window that opens by itself appears 5 s later than today; the tutorial starts exactly as now.

## Source of truth
DECISION_LOG 2026-12-03 "owner: spawn pop-ups 5 s later; tutorial in RC10". Spawn = the moment `CompanyReady` turns true (main.server.lua ~1325, before the character loads); all auto pop-ups key off it.

## Implementer tier
Tier: S. Reason: client timing of three pop-ups and one config value; no server change.

## Skill checks
- Luau: `--!strict`; `if` expressions, not `a and b or c`.
- GUI: no layout change; modal claiming as today.
- Done = verified: headless green plus the Studio steps run by the playtester; 5 s and the tutorial scope are OWNER DECIDED.

## Scope (decided)
| Auto pop-up | File | Old delay after spawn | New |
|---|---|---|---|
| Daily/Quests panel auto-open (save with tutorial Done/Skipped) | `src/client/QuestPanel.lua` `checkAutoOpen` | 0 s (`task.defer`) | 5 s |
| "Welcome back!" card (returning save) | `src/client/ReturnHooks.client.lua` `tryWelcome` | `WelcomeDelaySeconds` 2 s | 7 s |
| First Robux offer of the session | `src/client/OfferPopup.client.lua` `updateReady` | `intervalSeconds` 300 s | 305 s (later slots keep 300 s spacing) |

Unchanged (not windows opened on spawn, or owner-excluded): tutorial hint bar, arrows and trail (`Tutorial.client.lua`, `TutorialTrail.lua`; owner 2026-12-03 "tutorial soll noch in den release rein": starts at spawn as now); goal banner (CM2-GOALPOP bar); toasts incl. the welcome-gift toast; storm banner; save and plot picker (before spawn); notification opt-in; session card.
The delayed pop-ups must never cover or block the tutorial's first step; the existing gates guarantee it and stay as they are: QuestPanel returns "Tutorial" while the step is not Done/Skipped, Welcome only for returning saves (`ReturnHooks.isReturning`), OfferPopup hides while `tutorialActive()`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `GameConfig.SpawnPopups` |
| `src/shared/SpawnPopups.lua` | New | `SpawnPopups.delay` |
| `src/client/QuestPanel.lua` | Change | wait before auto-open |
| `src/client/ReturnHooks.client.lua` | Change | welcome wait |
| `src/client/OfferPopup.client.lua` | Change | first slot |
| `tests/studio/Cases/SpawnPopups_Test.lua` | New | headless |

## Data and config
- `GameConfig.SpawnPopups = { ExtraDelaySeconds = 5 }` (OWNER DECIDED 2026-12-03), placed right after `GameConfig.ReturnHooks`, comment `-- CM2-SPAWNPOP: extra wait for windows that open by themselves after spawn (owner 2026-12-03).`
- No save field, no remote, no string key.

## Steps
1. `src/shared/SpawnPopups.lua` (`--!strict`, header comment naming CM2-SPAWNPOP): `require(script.Parent.GameConfig)`; `function SpawnPopups.delay(baseSeconds: number): number` returns `baseSeconds + GameConfig.SpawnPopups.ExtraDelaySeconds`.
2. QuestPanel: require `SpawnPopups` from `Shared` the way the file requires other shared modules. Add state `local autoOpenAt = os.clock() + SpawnPopups.delay(0)`. Add `local function scheduleAutoOpen()` that sets `autoOpenAt = os.clock() + SpawnPopups.delay(0)` and calls `task.delay(SpawnPopups.delay(0) + 0.1, checkAutoOpen)`. In `checkAutoOpen` add, after the `"Tutorial"` branch and before `"Modal"`: `elseif os.clock() < autoOpenAt then autoOpenState = "Waiting"`. In the `CompanyReady` handler call `scheduleAutoOpen()` when it turned true (before the existing `task.defer`). At the end of setup, call `scheduleAutoOpen()` if `CompanyReady` is already true. Keep every existing `task.defer(checkAutoOpen)` (stale delayed calls are harmless). A tutorial finishing later still opens the panel at once.
3. ReturnHooks: require `SpawnPopups`; `task.wait(config.WelcomeDelaySeconds)` → `task.wait(SpawnPopups.delay(config.WelcomeDelaySeconds))`. `WelcomeDelaySeconds` stays 2.
4. OfferPopup: require `SpawnPopups`; in `updateReady` `nextAt = os.clock() + interval()` → `nextAt = os.clock() + SpawnPopups.delay(interval())`. Nothing else (Studio attribute `StudioIntervalSeconds` still shortens `interval()`).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| SpawnPopups_Test | extra delay is five seconds | `GameConfig.SpawnPopups.ExtraDelaySeconds == 5` |
| SpawnPopups_Test | delay adds the extra wait | `delay(0) == 5`, `delay(2) == 7`, `delay(300) == 305` |
| SpawnPopups_Test | welcome follows the quest panel | `delay(GameConfig.ReturnHooks.WelcomeDelaySeconds) >= delay(0) + 2` |

## Playtest (Studio, via playtester)
Batched, desktop 1564x730. t0 = the client time `CompanyReady` turns true; poll every 0.5 s.
1. Smoke run.
2. Fresh Play session, save with tutorial Done, daily claimable or not: `QuestUI` attribute `AutoOpenState` reads `Waiting` at t0+1 s..t0+4 s; the Quests panel opens between t0+5.0 s and t0+6.5 s.
3. Same session start: close the Quests panel as soon as it opens; the `ReturnUI` "Welcome back!" card is not visible before t0+7.0 s and appears within 2 s after the panel closes (or by t0+8 s if it was closed earlier).
4. Fresh Play session, set `OfferUI` attribute `StudioIntervalSeconds = 10` before picking the save, close Quests/Welcome at once: the first offer shows not before t0+15 s and by t0+16.5 s.
5. New save (tutorial step Stock): the tutorial hint bar shows within 2 s of t0 as before; until t0+20 s no Quests, Welcome or Offer window opens over it (`AutoOpenState` = `Tutorial`).

## Acceptance
- Checks: `lune run tools/check.luau` green; test count = the count on `main` before this task + 3, all passed.
- Each scope-table pop-up opens ≥ old delay + 5 s after spawn, driven by the one constant.
- Tutorial timing unchanged (step 5); no delayed pop-up covers its first step.
- No `src/server` diff.

## Out of scope
Everything in "Unchanged" above; the later offer spacing.
