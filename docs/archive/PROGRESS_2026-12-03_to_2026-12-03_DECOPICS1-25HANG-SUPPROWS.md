## 2026-12-03 CM2-DECOPICS part 1 reviewed: sheets 8-11 cut (tier S, no plan; reviewer, main; commit 9621acf)
- Scope: step (1) only (cut + manifest) plus registering the images for the owner upload; steps (3) and (4) (generate, wiring) follow after the upload, task not ticked.
- 31 new 256x256 PNGs in `assets/ui/png/art/` (6 reveal/badge/door pieces, 25 `decor_<Id>`), 31 `art_*` manifest entries, 4 SOURCES entries in `tools/ui/cut_raw.py`.
- Checks: `lune run tools/check.luau` PASS tests=1467/1467; `cut_raw.py` 127 pieces; `ui_assets check` ok (150); the 25 decor names match the GameConfig footprint ids and the prompt table; contact sheet of all 31 on magenta shows no backdrop left (0 opaque edge pixels).
- Nothing under `src/` or `tests/` is part of this commit. Studio: not run (no code change).

## 2026-12-03 CM2-25HANG reviewed and committed; CM2-50 full run 2 recorded (reviewer, main; plan `docs/plans/CM2-25HANG.md`, tier L; code 4a0a558)
- Review: `markDeleted` refuses an own lock only while a live session holds it or it is unexpired; `_lockedByOther` and `load` untouched; `PlaytestBeat` every 0.5 s, `stallVerdict`, `BEAT_STALE_SECONDS = 5`; TEST_PLAN triage added. Own decisions: none. `lune run tools/check.luau` PASS tests=1467/1467 (stylua, selene, rojo ok; +3 as planned).
- Studio (playtester, 931473d7, 46eac1e plus 25HANG via Rojo): full run 108 steps, no stall; `PlaytestBeat` age max 0.52 s, step 25 SAVE_SWITCH PASS (the step that hung before). Plan step "delete leftover Reveal Test save": BLOCKED, `SaveNotFound` (save already gone), so the stale-lock delete is proven by the 2 headless tests only. CM2-25HANG ticked.
- Full run totals: 100 PASS, 7 FAIL, 1 SKIP. FAIL 13 LOAD (order #2720 not netted), 14 ISOLATION_CARRY (PASS on rerun), 16 EXPIRY (missedPickups +1, expected +2), 37 NPC_WALK and 78 NPC_ONE_SPACE (order already carried before loading), 54 TUTORIAL_FLOW (PASS on rerun), 94 NET_ELECTRIC (teleport target missing). Rerun of the failed steps: 16 PASS, 5 FAIL, 2 SKIP; still failing 16, 37, 78, 94; new 11 RESPAWN (order not released within 5 s; passed in run 1), so 12 and 13 skipped. Smoke rerun 13/13 PASS. Console: DataStore queue warnings x4, the expected step 64 `[ART] MissingArtAsset Trees/FallbackProbe/Small`, no `[ChristmasMarket2]` error. "Pause on exceptions" setting not read. The owner played in the same Studio place right before, which may have influenced 16/37/78/94.
- CM2-50 not ticked: persistent FAIL 16, 37, 78, 94, flaky 11, 14, 54; a fix task follows (planner). Steps 97 and 100 PASS in this run (CM2-97FIX confirmed). Index: CM2-25HANG had no row; Updated line only.

## 2026-12-03 CM2-SUPPROWS reviewed and committed (reviewer, main; tier S, no plan; backlog entry)
- Code: `UiTheme.tabRowLayout` (picture 72/42, text shift 12/4, new `textSize` 19/15 in the result and the type), `TabLayout.applyRow` (Name and Info use `rl.textSize`), `UiTheme_Test` (pins updated, new test "supplier rows larger (CM2-SUPPROWS)"). Buttons, row heights, `tabListLayout`, server, keys unchanged; only caller is `SupplierTab`.
- Checks: `lune run tools/check.luau` PASS (stylua, selene, rojo ok), tests 1468/1468; implementer's `ui_scan` 0 hits.
- Studio: deferred (batch); queued in "Studio-Test ausstehend" (desktop 72/19/100 px, TextFits, probe 0; phone 42/15, buttons at least 44 px). Not run.
- Index: row removed, 37 rows. Implementer's own decisions: none.

