# CM2-BREAKART2 — Fourth break-area seat (log stool for the Netter)

Written by: `planner` (Opus 5.5). Implemented by: `modeler`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
`Props/BreakCampfire` gets a second log stool at the fourth seat (`GameConfig.Staff.BreakArea.Logs[4]`), so the Netter rests at a seat like the Cashier, Lot Worker and Lot Manager. This run: source and preview only, offline.

## Source of truth
- Backlog entry CM2-BREAKART2 (`docs/CLAUDE_BACKLOG.md`), filed from the CM2-NET3 playtest.
- `docs/plans/CM2-BREAKART.md` (geometry, colliders, budget); `docs/MODEL_INTEGRATION.md` "Break area art (CM2-BREAKART)".
- `GameConfig.Staff.BreakArea`: `Logs[4]` = (0, -2.4), `RestPoints[4]` = (0, -3.6), `Roles[4]` = Netter (CM2-NET3).
- Seat placement (planner ruling, minor): like the other three seats, the new seat sits on the `Logs` ring (r 2.4) and the rest point (r 3.6) stays free, because staff stand at the rest point facing the fire. A seat on (0, -3.6) itself would block the Netter's goal.
- Mapping: `syncBreakArea` turns the model so the `Stool` attachment (Blender +Y 2.4) points at `Logs[1]` = (0, +2.4). `Logs[4]` is the opposite point, so Blender (0, -2.4) lands on `Logs[4]` whatever the handedness. No code change is needed.

## Implementer tier
Tier: MODEL. Reason: one edit to an existing Blender model under `assets/art/**`, no code. Quality tier **A** (unchanged; on every player's lot, seen daily).
Fully offline: yes. Blender plus `art.luau export`/`render`/`verify` and `tools/check.luau`; no API key, no upload, no Studio.

## Skill checks
- cm2-modeling: build via `build.py` + kit, `CM2_KIT_OK` line, export, render, compare `preview_34.png`; at most three render rounds.
- cm2-modeling: low-poly flat shading, 8 sides on the stump, bevel 0.04 on wood, colour pairs (BarkBrown / WoodWarm / WoodWarmShade), no textures.
- cm2-modeling: budget stays at the `asset.json` limits (2400 triangles, 9 MeshParts); no new palette key.
- roblox-building: seat height about 1-1.5 studs; colliders are unrotated boxes; no loose parts; provenance recorded (original, cm2 kit).
- roblox-building: offsets from the model origin only; footprint stays within ±3.95 (break-area keep-clear `HalfSize` 4).
- Rojo plus repository is the source of truth; no Studio-only change. The integrated `.rbxm` is not touched in this run.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `assets/art/source/Props/BreakCampfire/build.py` | Change | `STOOL2`, `stool2()`, its collider; docstring |
| `assets/art/source/Props/BreakCampfire/model.blend` (+ `model.blend1` the kit writes) | Change | rebuilt by Blender |
| `assets/art/previews/Props/BreakCampfire.png`, `BreakCampfire_front.png` | Change | copies of the new `preview_34.png`, `preview_front.png` |

Not touched: `asset.json` (keep `version` 2 and the `upload` block: a version bump without a new `.rbxm` makes `art.luau verify` fail with `ART_VERSION_MISMATCH`), `assets/art/rbxm/Props/BreakCampfire.rbxm`, `src/**`, `tests/**`, `docs/MODEL_INTEGRATION.md`.

## Data and config
No config change. `GameConfig.Staff.BreakArea` unchanged. Budget unchanged (`maxTriangles` 2400, `maxMeshParts` 9). Today's build: 1786 triangles, 9 MeshParts; expected after: about 1900-1950, still 9 (no new colour).

## Steps
1. `build.py`: add constant `STOOL2 = (0.0, -2.4)` under `STOOL`. Docstring line "Seats match ..." becomes: `Seats match GameConfig.Staff.BreakArea.Logs (benches at x = +-2.4 = Logs 2/3, stool at +Y 2.4 = Logs 1, second stool at -Y 2.4 = Logs 4, CM2-BREAKART2).`
2. Add `stool2()` (a slightly shorter, thinner stump, turned differently so the two stools do not look copied):
   - `K.cylinder("Stool", "BarkBrown", 0.5, 0.95, (x, y, 0.95 / 2), rot=(0, 0, -19), verts=8, bevel=0.04)`
   - `K.cylinder("StoolTop", "WoodWarm", 0.45, 0.05, (x, y, 1.0 - 0.025), rot=(0, 0, -19), verts=8)`
   - `K.cylinder("StoolRing", "WoodWarmShade", 0.27, 0.06, (x, y, 0.95 + 0.03), rot=(0, 0, 7), verts=8)`
   - `K.cylinder("StoolTop", "WoodWarm", 0.13, 0.07, (x, y, 0.95 + 0.035), rot=(0, 0, -12), verts=8)`
   with `x, y = STOOL2`. No random calls (keeps every other part identical to today's build).
3. In `build()`: call `stool2()` directly after `stool()`; add `K.collider("Stool2", (1.0, 1.0, 1.0), (STOOL2[0], STOOL2[1], 0.5))` after the `Stool` collider. No new attachment (`requiredAttachments` stays `["Stool"]`).
4. Build: `blender -b --factory-startup --python assets/art/source/Props/BreakCampfire/build.py -- --out assets/art/source/Props/BreakCampfire/model.blend` → `CM2_KIT_OK`, triangles ≤ 2400, meshparts = 9. Over budget: stop and report (do not raise limits, do not drop other parts).
5. `lune run tools/art/art.luau export Props/BreakCampfire`, then `render Props/BreakCampfire`. Check `preview_34.png` and `preview_front.png`: the new stool stands on the patch opposite the first stool, clear of the stones, the 270° fire log and the snow lumps; reads as end-grain log stump (tier A checklist: silhouette, 2-3 shape levels, end grain).
6. Copy the two previews to `assets/art/previews/Props/BreakCampfire.png` and `BreakCampfire_front.png`.
7. Do not run `upload`/`build`/`normalize`. Provenance line for the reviewer's PROGRESS entry: "original, cm2 kit, 2026-12-04, source only, upload pending (owner batch)".

## Tests (headless)
None new; `art_pipeline.luau` and `art.luau verify` cover the contract.

## Playtest (Studio, via playtester)
None in this run (the integrated `.rbxm` is unchanged, so nothing changes in Studio). See Later steps L3.

## Acceptance
- `CM2_KIT_OK` within 2400 / 9; `export` report has 5 colliders (`BenchLeft`, `BenchRight`, `Stool`, `Stool2`, `FirePit`) and attachment `Stool`; footprint within ±3.95.
- `rojo build release.project.json -o release.rbxlx`, then `lune run tools/art/art.luau verify release.rbxlx` → 0 pending, 0 failed.
- `lune run tools/check.luau` PASS, test count unchanged.
- Previews show four seats (two benches, two stools).
- Reviewer: tick nothing yet; CM2-BREAKART2 stays open until L1-L3 are done (backlog status: "source done, upload pending").

## Later steps (not in this run)
- **L1 owner batch upload** (after the code freeze, with the PC key): run `lune run tools/art/art.luau build Props/BreakCampfire` without editing `asset.json` (the source SHA differs, so it re-uploads without `--force`, and `uploadArt` bumps `version` 2 to 3 itself; a manual bump would end at 4); new `.rbxm` with `ArtVersion` 3; re-run `verify` and `check.luau`. Tier MODEL, no code.
- **L2 docs** (after the CM2-VIP edits to `docs/MODEL_INTEGRATION.md` are committed): in "Break area art (CM2-BREAKART)" replace "two benches, log stool" with "two benches, two log stools (`Logs` 1 and 4, CM2-BREAKART2)".
- **L3 Studio**: step 45 `STAFF_BREAK` PASS with the art model; `setStaff Netter 1` and tire it (`setStaffEnergy Netter 21`) → the Netter rests at rest point 4 behind the new stool. No code change needed: `syncBreakArea` yaw already maps Blender -Y 2.4 onto `Logs[4]`, and the procedural fallback already builds `Seat_4`.

## Out of scope
Break area config, staff pathing, sit animation, a `Stool2` attachment, new palette keys, `src/**` changes, upload.
