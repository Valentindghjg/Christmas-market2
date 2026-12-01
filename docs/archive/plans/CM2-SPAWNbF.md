# CM2-SPAWNbF — Fix the CM2-SPAWNbT Studio FAILs: entrance spawn, funnel step 2, stand collision group

Written by: `planner-high`. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A player who presses Start, dies or plays a save without a character lands at the lot's `EntranceSpawn` (not at the world origin); the Onboarding funnel logs "Save chosen"; the full run has no FAIL in steps 37-39 and 81.

## Source of truth
Backlog CM2-SPAWNbT (d) and its Studio run 2026-12-01 (place 92354134900807, `main` 106e5ee): full run 78/82, FAIL 37, 38, 39, 81; J4, J8, J9 FAIL (position). Plans `docs/archive/plans/CM2-SPAWNa.md`, `docs/plans/CM2-SPAWNb.md` (step 7, A1.2). PRODUCT_SPEC "Join flow".

## Diagnosis (from the code at 106e5ee)
| FAIL | Cause | SPAWN-caused |
|---|---|---|
| J4, J8, J9: root at (0, 3.3, 0) | Every `AirJoin` character comes from `LoadCharacter` (activation, Died handler, hook). `CharacterAdded` runs `spawnAtClaimedPlot` with no yield (Humanoid and root exist already), so `PivotTo` runs before the engine parents and places the character; with no `SpawnLocation` in the place the engine puts it at the origin, on `MainRoad` (top 0.35 + hip height = 3.3). Strong candidate, not proven in Studio; the fix adds a reading (`SpawnRepivots`) that confirms it. Step 81 missed it: its character was alive at Start (activation pivots an existing character), and the step failed before its respawn part. | Yes (SPAWNa/b) |
| 81 "3 onboarding steps": 1, 3, 4 | `Save.Start` activates inside `saveSlots:handle`; the activation handler marks `PlotChosen` (3) first, then `handleSaveAction` marks `SaveChosen` (2), which `mark` drops (only ascending). `Save.Plots` (step Funnel) marks 2 before activation, hence its PASS. | Yes (SPAWNa path) |
| 37 "stand part not LotStructure (Plot_01 ComputerSpot)" | `WorldService.addComputer` (KID2, `febb886`) adds `ComputerSpot` to the HQ model after `setCollisionGroup`, so it stays in `Default`. First full run since KID2. | No (KID2) |
| 38, 39 "npcVisit failed: NoStock" | Cascade: 37 fails in `checkStandsAndCharacter` before `ensureDouglas(4)`, so the lot has no placement; 38 and 39 never stock themselves. | No |

One task (all four block the CM2-SPAWNbT re-run and RC8; 37-39 is a two-line fix).

## Implementer tier
Tier: L. Reason: a bug whose cause is not proven (engine spawn placement race), fixed in the server character lifecycle; plus small fixes.

## Skill checks
- luau-patterns: bounded waits only (no unbounded `while` on an Instance); every loop re-checks `player.Character == character` and `PlotId` and returns when they change; no new connection without an owner.
- luau-patterns: `task.wait()` loops are justified here (engine placement has no signal); cadence and limits come from `GameConfig.Start`.
- analytics: funnel steps stay once per player and ascending; the dashboard back-fills skipped steps, but our trace (`funnelLog`) must show 1..4 for a Start join.
- tooling: new pure logic gets a headless test; the runner change keeps step IDs and names.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | 4 keys in `GameConfig.Start` |
| `src/server/Services/AirSpawn.lua` | Change | `shouldRepivot` |
| `src/server/main.server.lua` | Change | `spawnAtClaimedPlot` waits and settles; activation uses `funnel:activated` |
| `src/server/Services/OnboardingFunnel.lua` | Change | `activated` |
| `src/server/Services/WorldService.lua` | Change | `ComputerSpot` collision group |
| `tests/studio/Cases/AirSpawn_Test.lua`, `tests/studio/Cases/OnboardingFunnel_Test.lua` | Change | 1 test each |
| `tests/studio/Playtest/Steps/StartFlow.lua` | Change | step 81 covers join without a character and a death |
| `tests/studio/Playtest/Steps/Npc.lua` | Change | steps 38, 39 stock themselves |

## Data and config
`GameConfig.Start` gains (comment: "CM2-SPAWNbF: spawn settling after LoadCharacter"):
| Key | Value | Tag |
|---|---|---|
| `SpawnParentTimeout` | 10 (s, wait for the character to enter the workspace) | PROVISIONAL |
| `SpawnSettleSeconds` | 0.5 (s, watch window after the pivot) | PROVISIONAL |
| `SpawnSettleRange` | 12 (studs; the origin misplacement is 43-118, a walking player covers 8 in 0.5 s) | PROVISIONAL |
| `SpawnMaxRepivots` | 2 | PROVISIONAL |
No schema, remote, money or save change.

## Steps
1. **AirSpawn.lua**: add `function AirSpawn.shouldRepivot(distance: number, repivots: number, range: number, maxRepivots: number): boolean` = `distance > range and repivots < maxRepivots`. Comment: "True while a fresh character stands off its spawn target and re-pivots are left (CM2-SPAWNbF)."
2. **main.server.lua `spawnAtClaimedPlot(player, character)`** (signature unchanged; it may yield; the activation path already calls it through `task.spawn`, `CharacterAdded` calls it directly as now). Lookup of `plotId`, plot, `spawnName`, `spawn`, `root` and `rise` unchanged; return early as now when one is missing. Then:
   1. `local target = spawn.CFrame + Vector3.new(0, rise, 0)`; `local start = config.Start`.
   2. Wait for the workspace: `deadline = os.clock() + start.SpawnParentTimeout`; `while not character:IsDescendantOf(workspace) do` return if `player.Character ~= character` or `os.clock() > deadline`; `task.wait()` `end`.
   3. `task.wait()` once (the engine's own placement runs first), then return if `player.Character ~= character` or `player:GetAttribute("PlotId") ~= plotId`.
   4. `character:PivotTo(target)`; `funnel:mark(player, "AtLot")` (moved here, still only after a pivot).
   5. Settle: `repivots = 0`, `settleEnd = os.clock() + start.SpawnSettleSeconds`; `while os.clock() < settleEnd do task.wait()`; return on the same two guards as 3; `distance = (root.Position - target.Position).Magnitude`; if `AirSpawn.shouldRepivot(distance, repivots, start.SpawnSettleRange, start.SpawnMaxRepivots)` then `character:PivotTo(target)`, `repivots += 1` `end`.
   6. `character:SetAttribute("SpawnRepivots", repivots)`; if the final distance `> start.SpawnSettleRange`: `warn(string.format("[ChristmasMarket2] spawn not settled for %d: %.1f studs from %s %s", player.UserId, distance, plotId, spawnName))`.
   Comment above the function: "CM2-SPAWNbF: LoadCharacter fires CharacterAdded before the engine parents and places the character (at the origin without a SpawnLocation); pivot once it is in the workspace, then re-pivot while it lands off target."
3. **OnboardingFunnel.lua**: add `function OnboardingFunnel:activated(player: Player)` = `self:mark(player, "SaveChosen")` then `self:mark(player, "PlotChosen")`. Comment: "A save went live on a plot: a save was chosen, then the plot (a Start join activates before handleSaveAction marks the save)."
4. **main.server.lua** activation handler: `funnel:mark(player, "PlotChosen")` → `funnel:activated(player)`. In `handleSaveAction` keep the `SaveChosen` mark; replace its comment with "CM2-ONB1: Save.Plots marks the save before activation; activation marks it too (funnel:activated). CM2-SPAWN: a Start failure never sets CompanyError; the save panel shows it."
5. **WorldService.lua `addComputer`**: after `spot.CanTouch = false` add `spot.CollisionGroup = STRUCTURE_GROUP`.
6. **Steps/StartFlow.lua, step 81** (ID, name, deps unchanged; update the header comment):
   - (1) after `saveActOk("Save.Hold", { plotId = plotId })` and before `Save.Start`: `local before = realPlayer(); local oldCharacter = before.Character; before.Character = nil; if oldCharacter then oldCharacter:Destroy() end` (an air join has no character). The existing 20 s entrance poll and the funnel 1..4 check stay; inside the poll also require `current.Character ~= oldCharacter`.
   - (2) respawn hook: unchanged.
   - (3) new, after (2): `local dying = realPlayer().Character`; set its Humanoid `Health = 0`; poll `Players.RespawnTime + 10` s for `realPlayer().Character ~= dying and rootAt(spawn) ~= nil`; failure text `"no new character at the entrance of <plotId> after a death"`. Get `Players` via `game:GetService("Players")`.
   - Return `"join P, entrance spawn, respawn ok, death respawn ok"` (P = `plotId`).
7. **Steps/Npc.lua**: first line of `npcGiveUpStep`: `ensureDouglas(2)`; first line of `npcRejoinStep`: `ensureDouglas(1)`. Comment: "CM2-SPAWNbF: stocks itself, so a failed step 37 does not cascade."

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `AirSpawn_Test.lua` | `shouldRepivot: off target with tries left` | `(118, 0, 12, 2)` true; `(118, 2, 12, 2)` false; `(5, 0, 12, 2)` false; `(12, 0, 12, 2)` false |
| `OnboardingFunnel_Test.lua` | `activation logs the save before the plot` | begin, `activated`, `mark AtLot` → onboarding steps `{1, 2, 3, 4}`; second player: begin, `mark SaveChosen`, `activated` → `{1, 2, 3}` (no duplicate) |

## Playtest (Studio, via playtester)
Place 92354134900807, Rojo at the fix commit. This is the CM2-SPAWNbT re-run; record results under both tasks.
1. `runPlaytest {mode="full"}` → 82 steps PASS, incl. 37, 38, 39, 81 (81 returns `"join Plot_0x, entrance spawn, respawn ok, death respawn ok"`). No `spawn not settled` warning.
2. SPAWNb J4 (Start from the save panel): root within 6 studs of the held lot's `EntranceSpawn`; read `Character:GetAttribute("SpawnRepivots")` and record it (≥ 1 confirms the engine placement race; 0 means the parent wait alone fixed it). Screenshot.
3. J8 (kill on a lot) → new character within `RespawnTime + 2` s at the entrance (≤ 6 studs).
4. J9 (`leaveSave` + kill, then Save.Play via hook) → Health 100, at the entrance (≤ 6 studs).
5. If 2-4 still FAIL: record root position, `SpawnRepivots`, any `spawn not settled` warning; the task stays open (cause disproved, planner amends).

## Acceptance
- Checks: `lune run tools/check.luau` PASS (stylua, selene, headless tests, rojo build; expected 979/979 = 977 + 2).
- Playtest 1-4 PASS with readings in PROGRESS; then CM2-SPAWNbT re-runs its open parts (it is satisfied by step 1-4 here when the same run covers them).
- Funnel: a Start join logs Onboarding 1 "Joined", 2 "Save chosen", 3 "Plot chosen", 4 "At own lot".
- Every `ComputerSpot` is in `LotStructure` on all six plots (step 37).

## Out of scope
The "Rewards & quests" window in the J4 landing: it is the designed daily-reward auto-open (`QuestPanel` `AutoOpenState = "Opened"` once `CompanyReady`); a timing change is UI work (UIREF-HUD). `Player:Move called, but player currently has no character` (client control script before the first character; harmless). `ContentId rbxassetid://203785492` asset-type warning (pre-existing). SpawnLocation-based spawning (`Player.RespawnLocation`). J7 phone part (PC-14). The CM2-SPAWNc dead ends.

## Amendment 1 (2026-12-01): playtest FAIL 12 WRONG_CAR, 43 LOT_LIKE
Run on the uncommitted fix: smoke 13/13, J4/J8/J9 PASS (`SpawnRepivots` 0), full 78/82; FAIL 12 "order <n> not carried again" (2/2 re-runs; 13, 15 SKIP), 43 OutOfReach (1 of 3).
**Cause (confirmed from the code):** `spawnAtClaimedPlot` now yields (parent wait, one frame, 0.5 s settle) and pivots to the entrance afterwards. Step 11 passes as soon as the new character exists and the order is released (`releaseCarried` runs in `CharacterAdded` before the yield); step 12 then `teleport`s to the pickup tree, and the late pivot or a re-pivot (distance > 12) puts the character back at the entrance, so the carry prompt is out of reach. 43: step 42's `rejoin` activates with a living character, which `task.spawn`s `spawnAtClaimedPlot`; when 43's first `teleport` lands inside that window it is undone (intermittent, step 42 waits up to 2 s after the rejoin). Before the fix the pivot ran synchronously, hence the PASS at 106e5ee. Server behaviour stays as is (no server code moves player characters; J4 to J9 need it); the fix gives the runner a signal to wait on.
### Fix steps
A1. **main.server.lua `spawnAtClaimedPlot`**: right after the early return on missing `spawn`/`root`, `character:SetAttribute("SpawnSettling", true)`. Every later exit (each `return` in the parent wait, after the frame wait, in the settle loop, and the normal end after the warn) first runs `character:SetAttribute("SpawnSettling", nil)`, through a local `local function finish() character:SetAttribute("SpawnSettling", nil) end`. Comment: "CM2-SPAWNbF: true while this function may still pivot the character (tests wait for it)."
A2. **tests/studio/Playtest/Support/Base.lua `teleport`**: after the `character ~= nil` check and before `PivotTo`: `local settled = poll(function() return model:GetAttribute("SpawnSettling") ~= true end, 12)`; `check(settled, "character still settling at its spawn after 12 s")`. (12 = `SpawnParentTimeout` 10 + settle 0.5 + margin.)
A3. **tests/studio/Playtest/Steps/Core.lua step 11**: inside the poll also require `character:GetAttribute("SpawnRepivots") ~= nil` (the settle finished; the attribute is set only at its normal end); poll timeout 3 → 5 s; failure text unchanged.
No config, headless test or schema change; checks stay 979/979.
### Playtest (replaces nothing above; run after A1-A3)
P1. Smoke 13/13 PASS.
P2. Steps 10, 11, 12, 13, 15 in order (re-run twice): all PASS; 12 returns "wrong car refused".
P3. Steps 42, 43 in order (re-run three times): all PASS.
P4. J4, J8, J9 as in Playtest 2-4: PASS (≤ 6 studs), `SpawnRepivots` recorded, `SpawnSettling` nil on the character after 1 s, no "spawn not settled" warning.
P5. Full run: 82/82 PASS (the CM2-SPAWNbT re-run). If 12 or 43 still FAIL: record the character's `SpawnSettling`/`SpawnRepivots` and root position at the failing teleport; the task stays open.
