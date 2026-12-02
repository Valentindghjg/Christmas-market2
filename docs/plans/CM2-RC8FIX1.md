# CM2-RC8FIX1 — ComputerSpot follows the HQ's rotation (soak 03b HQ2_MIRROR)

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Playtested by: `playtester` (Haiku 5.5). Reviewed and committed by: `reviewer` (Sonnet 5.5, high). Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The lot computer's invisible `ComputerSpot` part is oriented with its HQ, so the north and south HQ2 are exact mirrors and the CM2-RC8 soak step `03b HQ2_MIRROR` passes again.

## Source of truth
- CM2-RC8 Studio run at HEAD 1439440: `[PLAYTEST] FAIL 03b HQ2_MIRROR | HQ2 part 26 (ComputerSpot) differs between the plots (0.000 studs)`; full run 88/88 PASS, other soak steps PASS.
- CM2-47 (step 03b) and CM2-KID2 (lot computer, febb886, 2026-11-30).

### Cause (found, not a test error)
- `tests/studio/Playtest/Steps/Soak.lua:477-485` compares each HQ part relative to the HQ pivot: position offset ≤ 0.05 **and** `LookVector`/`UpVector` dots ≥ 0.999. The message prints only the offset, hence "0.000 studs" for an orientation mismatch.
- `src/server/Services/WorldService.lua:644-645` (`addComputer`, added in febb886 CM2-KID2) builds `ComputerSpot` through `part(...)`, which sets only `Position` (`WorldService.lua:55`). The spot is therefore world-axis-aligned on every plot. The north HQ is turned 180° to face the road, the south one is not, so in pivot space the spot's LookVector is +Z on one plot and -Z on the other (dot = -1). Its position comes from the art's `Computer` attachment and mirrors correctly (offset 0.000).
- None of today's commits (4f8c6a5, 8956192, 4d801fb, CM2-UICENTER) touched this; the soak had not run since febb886. The test is right: a part of the HQ model must rotate with the HQ. The fix goes to the source, not to the step.

## Implementer tier
Tier: S. Reason: one-line orientation fix in existing world code plus one source-text check; cause known, no save, money, inventory or remote change.

## Skill checks
- roblox-building: offset sub-parts from the anchor's CFrame, never from world-axis guesses; the spot takes the HQ pivot's rotation.
- roblox-luau-core: keep `--!strict` typing clean; `CFrame.Rotation + Vector3` yields a CFrame at that position.
- roblox-collaboration-mode (autonomous): done means verified; the Studio soak must actually run and pass, never claimed from the headless check.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/server/Services/WorldService.lua` | Change | `addComputer`: orient `ComputerSpot` with the HQ |
| `tests/headless/run.luau` | Change | one source-text check |

## Data and config
None.

## Steps
1. `src/server/Services/WorldService.lua`, `addComputer(plot, model)`: directly after the `local spot = part(model, "ComputerSpot", ...)` statement (line 644-645), add exactly
   ```lua
   spot.CFrame = model:GetPivot().Rotation + at
   ```
   Extend the comment above `addComputer` by one line: `-- CM2-RC8FIX1: the spot takes the HQ pivot's rotation, so mirrored lots match (soak 03b).` Change nothing else (position, size, prompt, collision settings stay).
2. `tests/headless/run.luau`: after the CM2-NOLAYOUT block (the one printing `client > no Layout tile, key L kept (CM2-NOLAYOUT)`), add a block in the same pattern (`total += 1`, `pcall`, `[PASS]`/`[FAIL]` with `failures += 1`):
   - comment `-- CM2-RC8FIX1: the lot computer spot rotates with its HQ (soak 03b HQ2_MIRROR).`
   - body: `local world = fs.readFile("src/server/Services/WorldService.lua")`; `assert(string.find(world, "spot.CFrame = model:GetPivot().Rotation + at", 1, true), "ComputerSpot is not oriented with the HQ pivot")`
   - label: `world > ComputerSpot rotates with the HQ (CM2-RC8FIX1)`
3. Run `lune run tools/check.luau`; fix only formatting/lint the tools report.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/headless/run.luau` | `world > ComputerSpot rotates with the HQ (CM2-RC8FIX1)` | `addComputer` sets the spot's CFrame from the HQ pivot rotation |

The orientation itself needs real Instances; Studio step 1 proves it.

## Playtest (Studio, via playtester)
World wiring: playtest now (not queued). Smoke run plus:
1. `runPlaytest {mode="soak"}` (default minutes) → every soak step PASS, in particular `03b HQ2_MIRROR` PASS with no `differs between the plots` line; record its detail (part count, worst offset).
2. Smoke run: the tutorial/lot-computer steps that use `ComputerSpot` stay PASS (prompt still reachable; position unchanged by this fix).

## Acceptance
- Checks: `lune run tools/check.luau` green; expected test count `1108/1108` (baseline 1107 + 1).
- Studio: `runPlaytest {mode="soak"}` passes all steps including `03b HQ2_MIRROR`; smoke run PASS.
- PROGRESS entry names the cause (WorldService `addComputer`, world-axis spot since febb886) and the Studio evidence.

## Out of scope
- Changing step 03b or its message (it is correct; printing the orientation dot in the message is not needed).
- Moving the spot to the attachment's own CFrame or changing the art's `Computer` attachment.
- Backlog and index edits (another planner owns them now).
