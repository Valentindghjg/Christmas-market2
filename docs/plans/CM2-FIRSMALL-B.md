# CM2-FIRSMALL-B — Small and Medium models for the two special trees

Written by: `planner` (Opus 5.5). Implemented by: `modeler`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
`Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium}` exist as sources, `.blend` files and previews (4 models), so both specials have all three sizes (R5). This run: offline, source and preview only; the models stay unwired and not uploaded.

## Source of truth
- Backlog entry CM2-FIRSMALL-B; option B of `docs/plans/CM2-FIRSMALL.md`.
- DECISION_LOG 2026-12-03 "new tree species for every HQ" R5 (a species ships only with its three models landed and uploaded); "art uploads run by the owner in batches" R1/R2.
- Branch rule (base chat 2026-12-04): Rojo/Studio blocked, so this row runs on `wip/CM2-FIRSMALL-B` (cut from main aad3814): plan, build, headless checks; pushed, **not merged into main before the CM2-RC10 freeze** (Sun 2026-12-06 ~12:00 CET).
- **Dependency on CM2-V2-SPT is shipping only**: the specials go on sale with V2-SPT, so the models ship (upload, merge) with it. Building them now does not depend on V2-SPT.
- No code needs the new sizes: `TreeArt.artScale` keeps Display/Pickup at the art's native size and scales other roles to the primitive height; no game path requests a special in Small/Medium today (CM2-FIRSMALL findings). No tree size config in `src/` changes.

## Implementer tier
Tier: MODEL. Reason: 4 new tree models plus one builder constant under `assets/art/**`, no code. Quality tier **A** (trees for sale).
Fully offline: Blender, `art.luau`, `tools/check.luau`; no key, upload or Studio.

## Skill checks
- cm2-modeling: build via `build.py` + `K.run(..., tier="A")`; `CM2_KIT_OK` line; `export`, `render`, look at `preview_34.png`; at most three render rounds per species.
- cm2-modeling: low-poly flat shading, existing palette keys only (no new key), merge by colour; budget from `asset.json`.
- roblox-building: `ATT_TreeBase` at the foot (0,0,0); one unrotated `COL_Tree` collider; no loose parts.
- roblox-building / SKILLS_POLICY 5: original geometry from the cm2 kit; provenance recorded.
- Repository is the source of truth; work only in the worktree (Rojo does not serve it).
- collaboration-mode: autonomous; any budget overrun or visual doubt: stop and report, do not raise limits.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `assets/art/source/Trees/tree_common.py` | Change | per-size special classes and tiers (Step 1) |
| `assets/art/source/Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium}/build.py` | New (4) | copy of the species' `Large/build.py`, size swapped |
| `.../{Small,Medium}/asset.json` | New (4) | Step 2 |
| `.../{Small,Medium}/model.blend` | New (4) | Blender output |
| `assets/art/previews/Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium}.png` | New (4) | copies of `preview_34.png` |
| `docs/MODEL_INTEGRATION.md` | Change | lines 55 and 181 (Step 5) |

Not touched: both specials' `Large/` files, `assets/art/rbxm/**`, `src/**`, `tests/**`, the backlog (reviewer).

## Data and config
Size classes in the ratio of the other species (special/sale Large: H ×1.04, R ×1.065):

| Size | Sale H / R | Special H / R | Tiers (special) |
|---|---|---|---|
| Small | 6.0 / 1.9 | **6.24 / 2.02** | 8 |
| Medium | 8.0 / 2.5 | **8.32 / 2.66** | 9 |
| Large | 10.0 / 3.1 | 10.4 / 3.3 (unchanged) | 10 (unchanged) |

Budgets (PROVISIONAL, tier A, under the 4000/10 cap): `maxTriangles` 1600 and `maxMeshParts` 7 for all four (same as the special Large; Hollyberry's 30 berry balls are a fixed ~600 triangles at every size).

## Steps
1. `tree_common.py`:
   - Replace `SPECIAL_SIZE = {"H": 10.4, "R": 3.3}` with
     `SPECIAL_SIZES = {"Small": {"H": 6.24, "R": 2.02}, "Medium": {"H": 8.32, "R": 2.66}, "Large": {"H": 10.4, "R": 3.3}}  # CM2-FIRSMALL-B: sale ratio x 1.04 / 1.065`.
   - In `build()`: `cls = SPECIAL_SIZES[size] if sp.get("special") else SIZES[size]`.
   - `FrostcrownFir` and `HollyberrySpruce`: `"tiers": {"Small": 8, "Medium": 9, "Large": 10}`.
   - Docstring line 1-2: "2 special trees" → "2 special trees x 3 sizes (CM2-FIRSMALL-B)". Nothing else changes (seed, keys, accents).
2. Four model dirs. `build.py` = the species' `Large/build.py` with `"Large"` → `"Small"`/`"Medium"` in the call, the docstring title and the blender command line, and "(CM2-12)" → "(CM2-FIRSMALL-B)". `asset.json` (AssetSpec key order): `schemaVersion` 1, `artPath` `Trees/<Species>/<Size>`, `displayName` "Frostcrown Fir Small" / "Frostcrown Fir Medium" / "Hollyberry Spruce Small" / "Hollyberry Spruce Medium", `tier` "A", `version` 1, `maxTriangles` 1600, `maxMeshParts` 7, `requiredAttachments` [], `upload` with three `null`s.
3. Build each: `blender -b --factory-startup --python assets/art/source/Trees/<Species>/<Size>/build.py -- --out assets/art/source/Trees/<Species>/<Size>/model.blend` → `CM2_KIT_OK`, within budget. Over budget: stop and report (no limit raise, no part dropped).
4. `lune run tools/art/art.luau export <artPath>` then `render <artPath>` for each. Check `preview_34.png`: same silhouette family as the species' Large (topper star and frost underside on Frostcrown, berries visible on Hollyberry, snow bands not striped), and side by side the Small < Medium < Large steps match NobleFir's. Copy each to `assets/art/previews/Trees/<Species>/<Size>.png`.
5. `docs/MODEL_INTEGRATION.md`: line 55, replace "plus `Trees/FrostcrownFir/Large` and `Trees/HollyberrySpruce/Large`" with "plus `Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium,Large}` (Small/Medium CM2-FIRSMALL-B: H/R 6.24/2.02 and 8.32/2.66, tiers 8/9; source only until the owner upload)" and replace the last sentence ("The specials ... option B).") with "The specials' Small and Medium models exist as sources (CM2-FIRSMALL-B) and ship, uploaded, with CM2-V2-SPT." Line 181: "(specials 10)" → "(specials too)".
6. Do not run `upload`/`build`/`normalize`. Provenance line for the reviewer's PROGRESS entry: "original, cm2 kit (`tree_common.py`), 2026-12-04, source only, upload pending (owner batch after the freeze)".
7. Do not rebuild the two Large models. Self-check of Step 1: with `SPECIAL_SIZES["Large"]`, tiers 10 and seed offset 2, the Large build inputs are identical, so no `.blend`/`.rbxm` change for Large.

## Tests (headless)
None new (`art.luau verify` covers the contract).

## Playtest (Studio, via playtester)
None (no `.rbxm`, nothing changes in Studio). See L2.

## Acceptance
- Four `CM2_KIT_OK` lines within 1600 / 7; `export` report shows attachment `TreeBase` and collider `Tree` for each.
- `rojo build release.project.json -o release.rbxlx`, then `lune run tools/art/art.luau verify release.rbxlx` → `137 integrated, 4 pending, 0 failed` (pending = exactly the 4 new paths), exit 0.
- `lune run tools/check.luau` PASS, test count unchanged from main aad3814.
- Diff only in `assets/art/**`, `docs/MODEL_INTEGRATION.md`, this plan.
- Reviewer: commit on `wip/CM2-FIRSMALL-B`, push the branch, **do not merge**; backlog status "source done, upload pending (after freeze)"; do not tick.

## Later steps (not in this run; for the reviewer to name in the backlog)
- **L1 owner upload batch, open step after the freeze** (to file as a PC entry in "Für den Owner am PC" when the branch is picked up after the RC10 freeze; not filed now): from the worktree root, for each of the 4 artPaths `lune run tools/art/art.luau build <artPath>` (needs the Open Cloud key); then the reviewer runs `verify` (expect 141 integrated, 0 pending), commits `chore: upload special tree Small/Medium models (CM2-FIRSMALL-B)`, pushes the branch.
- **L2 merge and Studio** with CM2-V2-SPT: rebase-merge `wip/CM2-FIRSMALL-B` to main only when V2-SPT puts the specials on sale; Studio step 64 still PASS (it probes `FallbackProbe`, untouched).

## Out of scope
Wiring into GameConfig or shops, `src/**`/test changes, uploads, the Large models, new palette keys, the PC entry.
