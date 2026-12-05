# CM2-RC10-FULLFIX — Fix the 9 full-run failures of G9d-b + 32/33b

`planner-high` → `implementer`, `cm2-task`. **Branch** `wip/CM2-32-33b` (c62c559, schema 32). Test fixes plus one hint string; merges to main with 32/33b.

## Goal
Green full run (Studio 2026-12-05 at c62c559: 111/120, smoke 15/15, 104/105 PASS).

## Triage (a stale, b env/order, c bug: none found)
| Step | Class | Cause | On main? |
|---|---|---|---|
| 21 | b | Rojo live-sync duplicates (206 in edit mode). Repo clean: `assets/art/rbxm` mapped once, no same-name siblings, no code parents into ArtAssets | n/a |
| 48 | a | G9d-b 0a41f92: Staff.Roles 7; `ROLE_ORDER` Staff.lua:715 has 5 | no |
| 97 | a | literal 29, Progression.lua:529; schema 32 now | no |
| 61 | a | G9d-b `syncStations`: each `CheckoutCounter_2/_3` adds one tagged light (WorldService.lua:356); one plot at HQ ≥ 2 | no |
| 92b | a | DECORECON-b 977c72b: 25 → 34 decor ids | **yes** |
| 102 | b | (d) Shop.lua:612 spawns with no tree; ran on leftovers that new steps 104/105 now sell | latent |
| 101 | b | same: `npcVisit(8)` Vehicles.lua:458/500 never stocks | latent |
| 72c/72d | a | DECORECON-a 76ed392: FairPack 55000, ChristmasEvePack 110000 (the price fails, not "bought 0") | **yes** |

Side notes: `NpcWorldFailed plotFacing` = unit-test fake adapters (COCOA1/BUS, on main), noise. HQ hint: `hintKey` ignores the HQ (32/33b gap), step 7.

## Implementer tier
Tier: S. Reason: playtest expectations, one string and a pure helper; no save, money or remote change.

## Skill checks
- tooling: step 21 is fixed by a clean Rojo resync, never by code or a Studio-only edit.
- luau-core: `--!strict` clean; shared requires via `ctx.ReplicatedStorage:WaitForChild("Shared")`.
- localization: en + de keys; KID3 ERROR ≤ 8 words; LAYOUT5 en ≤ 49 chars.

## Steps (all paths under tests/studio/Playtest/Steps unless named)
1. **Staff.lua:715** `ROLE_ORDER` += `"Cashier2", "Cashier3"`; comment `CM2-G9d-b`.
2. **Progression.lua**: by line 49 `local BusinessState = require(ctx.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BusinessState")) :: any`; line 529 compares with `BusinessState.SCHEMA_VERSION`, message `"schemaVersion X, expected <SCHEMA_VERSION>"`.
3. **DayNight.lua step 61**, in the plot loop: for `station = 2, 3`, a child `CheckoutCounter_<station>` must hold exactly 1 tagged light (check as for car-park lamps); count them in `extra`. `level = plot:GetAttribute("HqLevel")`; `stations = if type(level) == "number" then GameConfig.Progression.HQ.tiers[level].checkoutStations else 1`; `check(extra == stations - 1, "<plot> has <extra> extra checkout counters, HQ level <level> expects <stations-1>")`. `expected += counterLights` (sum of `extra`); return string gets `, %d extra counter lights`; header comment names CM2-G9d-b counters.
4. **DecorPlace.lua:298** `#ids == 34`, message "expected 34", comment `25 + 9 premium (CM2-DECORECON-b)`. A later "no free back-area spot" → stop and report.
5. **Shop.lua** vipStep (d): `placeTree()` before `local leaveCash = ...` (line 611).
6. **Vehicles.lua** 101: `ctx.ensureDouglas(1)` right after `call("npcReset", nil)` in `offPath`, and right before `local started = os.clock()` in (a).
7. **HQ hint**: `LayoutView.hintKey(selected, empty, touch, hq: boolean?)`: after `empty`, `selected and hq == true` → `"layoutHintHq"`. LayoutMode.lua:180 passes `isHq`. Localization en `layoutHintHq = "Move or turn. Then Done."`, de `"Verschieben oder drehen. Dann Fertig."`. LayoutView_Test "hint key": `hintKey(true, false, true, true) == "layoutHintHq"`, `hintKey(true, false, false, false) == "layoutHintSelected"`. Localization_Test: the pair in "hq move keys"; `"layoutHintHq"` in the LAYOUT5 list.
8. **Events.lua**: 72c price 55000, `cash = 58000` (after: 3000); 72d price 110000, `cash = 111500` (after: 1500); update comments, return strings and header lines 26-30.
9. PROGRESS entry, "Studio-Test ausstehend" row; small commits, push the wip branch.

## Tests (headless)
`lune run tests/headless/run.luau`: **1688/1688** (asserts in existing tests). StyLua/Selene clean.

## Playtest (Studio, via playtester)
0. **Clean resync**: stop `rojo serve`; close Studio without saving; reopen; delete `ReplicatedStorage.ArtAssets` and `ServerStorage.UnitTest`; serve from the fix SHA, connect once. Command bar: no same-name siblings under ArtAssets; one `HqMove`, one `Stations` in `Playtest.Steps`. Else BLOCKED.
1. `runPlaytest {mode = "full", only = {"21", "48", "61", "72c", "72d", "92b", "97", "101", "102", "104", "105"}}` (adds smoke and needs; 104/105 precede 101/102 as in full). All PASS, smoke 15/15.
2. Layout mode, `layout select hq` → "Move or turn. Then Done."; a decor → "Move, turn or put away. Then Done.".

## Acceptance
Headless 1688/1688; playtest 1 and 2 PASS; then the 32/33b merge may go ahead.

## Out of scope
`plotFacing` fake warnings; SessionLocked at step 28; DataStore queue warnings.
