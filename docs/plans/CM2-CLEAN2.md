# CM2-CLEAN2 — Dead code and stale config sweep

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Remove code and config nothing reads, with no change in behaviour. Players notice nothing.

## Source of truth
- Backlog launch item 0e, entry CM2-CLEAN2 (Accept a-c).
- DECISION_LOG 2026-11-29 "repo cleanup first, then first-session onboarding overhaul" (A): the `UiSkins` text fallback stays; tests and `StudioTestService` stay.
- Precedent: CM2-SLIM8 (unused `Localization` keys; `teleportNoFreePlot` is live through `SaveErrorKeys`).

## Implementer tier
Tier: M. Reason: deletions in `CompanyStateService`, `GameConfig`, `UiTheme`/`UiKit` and `Localization`, where each must be re-checked by grep before it goes. No logic, save, money or remote change.

## Skill checks
Skills loaded: roblox-collaboration-mode, roblox-luau-core, roblox-tooling, roblox-localization.
- Luau: a key read through `pairs` or by a dynamic `t[name]` counts as used. The two removed table entries are safe: `UiKit.textOn` loops over `colors`, but no fill uses 110,70,38 (grep). `EmployeeService.hire` and `CompanyStaff` index `GameConfig.Employees[id]` and reject non-table entries.
- Localization: remove each key from both `en` and `de` (`Localization_Test` checks that both have the same keys). Keys built from a prefix stay (see "Kept").
- Tooling: CI gates on counts. Headless stays at 925 run, 925 passed (measured at `8dad3fa`). Run stylua and selene in check mode; do not rewrite files.
- Behaviour: delete only. Do not rename, reorder or reformat the code around a deletion.

## Investigation (at `8dad3fa`; how it was checked)
- Modules: every ModuleScript in `src/` is required from other `src` code. The four `LotManagerTabs/*Tab` modules are loaded through a built name (`UiTheme.LotManagerTabs[i].module` → `FindFirstChild`). Every `Cases/*_Test.lua` and every `Playtest/Steps|Support` module is run (by `RunUnitTest` discovery, the list in `RunPlaytest.lua` 334-366, or `run.luau`). **No module is removed.**
- Exports: the scan covered each `function M.x` / `M.x =` in every module, word-grep over `src` and `tests`. Three have zero uses (table below).
- GameConfig: the scan covered every key at every depth, word-grep over `src` and `tests` excluding `GameConfig.lua`. Only `Employees.BaseCapacity` is dead.
- Localization: the scan matched the 557 `en` keys against every quoted string in `src` and `tests`, then the `SaveErrorKeys` map, then the built prefixes. 7 keys are dead.

## Deletions
| # | File | Delete | Evidence |
|---|---|---|---|
| 1 | `src/client/UiKit.lua` | `UiKit.outlineText` (about lines 2031-2043, with its comment) | 0 uses; its own comment says "no current caller" |
| 2 | `src/shared/UiTheme.lua` | `Style.StrokeTitle = 1.5` (line 279) | only reader is #1 |
| 3 | `src/shared/UiTheme.lua` | `Colors.WoodDark = { 110, 70, 38 }` (line 200) | 0 uses in `src`/`tests` |
| 4 | `src/server/Services/CompanyStateService.lua` | method `setCustomerSequence` with its 2-line comment (about lines 96-102) | 0 callers; `StudioTestService` and `main.server.lua` do not call it; `_customerSequence` stays (lines 85, 690, 1180) |
| 5 | `src/server/Services/CompanyStateService.lua` | method `getPlacements` with its 2-line comment (about lines 1111-1119) | 0 callers (world visuals use `setPlacementsChangedHandler`) |
| 6 | `src/shared/GameConfig.lua` | `BaseCapacity = 2,` in `GameConfig.Employees`, and the 2-line comment above it (lines 314-316) | 0 uses; the HQ tier's `employeeCapacity` replaced it (`EmployeeService` line 10) |
| 7 | `src/shared/Localization.lua` | keys `lotStatus`, `layout`, `unavailable`, `orderComplete`, `bayCapacity`, `sellBack`, `stockingSize`, in `en` (lines 9, 16, 20, 39, 45, 50, 216) and in `de` (583, 590, 594, 613, 619, 624, 790) | no quoted use anywhere; not in `SaveErrorKeys`; no built prefix forms them (`main.server.lua` 649 says the review toast replaced `orderComplete`) |

Keep `sellBackHint` and `stockingSizeSegment` (both live). Delete only the key lines. If a deleted line had a trailing comment that belongs to the next key, keep that comment.

Docs touched by these deletions:
- `docs/UI_STYLE.md` line 17: replace `Card 1, Title 1.5 (`outlineText` only, no current caller))` with `Card 1)`.
- `CompanyStateService.lua`: the comment on `setPlacementsChangedHandler` stays as it is.

## Kept on purpose (do not remove)
- **The `UiSkins` flat fallback in full:** `UiSkins.lua`, `SkinPreload.lua`, `UiAssets.Enabled`, and `setFlatLook`, `festiveFlat` and the "flat code look" paths in `UiKit.lua`. No flat leftover is unreachable, so Accept (b) means nothing is removed.
- Localization keys built from a prefix: `shopName*`, `shopCategory*`, `decorName*` (Advent and Candle ids are live in `GameConfig`/`EventConfig`), `eventItem*`, `eventDesc*`, `board*`, `sizeShort*`; also the `saveError*` keys reached through `SaveErrorKeys`, and `teleportNoFreePlot`.
- `UiAssets` `icon_*` entries (built `"icon_" .. name`).
- GameConfig values used only by tests as invariants: `Customers.BaseParkingSpaces` (owner decision CM2-PARK), `Progression.HqParkingGate`, `Snow.MaxParticles`, and `Lighting.Static.*`. `run.luau` 343 compares `Lighting.Static.*` against both project files.
- `UiTheme.LotManagerTabs` entries `CatalogTab` and `AnalyticsTab`. They have no module, but the tabs and their "coming soon" placeholder are OBSERVED (reference section 4); removing them would change the UI.
- `release.project.json`, which CI and `run.luau` still use (outside `src/`/`tests/`), and the Swarve guard in `tests/tools/ui_scan.luau`, which stops the removed pack coming back.

## Steps
1. Re-run the evidence grep for each row #1-#7 (`grep -rnw <name> src tests`). If any row now has a use, skip that row and name it in the report.
2. Make the deletions #1-#7 and the `UI_STYLE.md` line edit.
3. Run the checks (Acceptance). Commit: `chore(CM2-CLEAN2): remove dead exports, config and localization keys`.
4. Add a PROGRESS entry "CM2-CLEAN2" listing the rows removed (with any skipped), the headless count and the ui_scan result. Tick the backlog line.

## Tests (headless)
No test is added or removed. The existing tests cover the change: `Localization_Test` (en/de parity), `UiTheme_Test`, `UiStyle_Test`, `GameConfig_Test`, `Progression_Test` and `EmployeeService_Test`. All must pass.

## Playtest (Studio, via playtester)
Smoke run only; this task adds no step. Expected: smoke run PASS, and no `UiKit`/`UiTheme` error in the client output when the Lot Manager (Employees tab) and HUD open.

## Acceptance
- `stylua --check src tests` passes; `selene src tests` reports 0 errors and 0 warnings; `rojo build default.project.json -o build.rbxlx` passes.
- `lune run tests/headless/run.luau`: `[SUMMARY] 925 run, 925 passed, 0 failed`.
- `lune run tests/tools/ui_scan.luau` exits 0.
- `grep -rnw "outlineText\|StrokeTitle\|WoodDark\|setCustomerSequence\|getPlacements\|BaseCapacity" src tests` finds nothing.
- Each of the 7 Localization keys is gone from both languages.
- Studio smoke PASS.

## Out of scope
- Backlog size: `docs/CLAUDE_BACKLOG.md` (87 KB) is left alone. Its ticked lines are already one-line archive pointers, and what remains is unticked entries; shrinking it belongs to CM2-BLIDX or a CM2-SLIM run.
- Lot Manager placeholder tabs, `release.project.json`, and refactors or renames. The ignored local fixture leftovers under `tests/fixtures/art/` are not tracked and not part of this task.
