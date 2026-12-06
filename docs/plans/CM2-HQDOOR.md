# CM2-HQDOOR — HQ 3 and HQ 4 door leaf stands open

`planner` 2026-12-06, backlog 54p. Branch `wip/CM2-HQDOOR` from `origin/main` 6ded3f96. All decided; if something is missing, stop and report.

## Goal
HQ 3 (AlpineHut) and HQ 4 (MountainChalet): the door leaf stands open 90° inward at the hinge jamb; from outside the room shows through the doorway. Colliders, attachments, src unchanged.

## Source of truth
CM2-HOTFIX2 plan; quality README (tier A, doors 4 × 7). Look: **swing 90° inward**, not removal: the leaf keeps the wreath (no free wall for it) and an empty frame reads as missing geometry.

## Implementer tier
Tier: MODEL. Reason: two HQ meshes change; no code. Quality tier **A** (HQ, budget H).

## Skill checks
- collaboration-mode: look fix only (freeze); no mechanic, no src.
- cm2-modeling: build order and `K.seed` unchanged (same jitter); triangles and MeshPart names unchanged; colliders never rotated.
- building: gap stays 4 × 7; leaf clear of the walk line (Entrance x ± 1); visuals non-colliding.
- lighting: no light change. Source of truth: repo only; only the owner uploads (PC-60).
- evidence: never claim a Studio step that was not run.

## Files
| File | Change |
|---|---|
| `tools/art/kit/cm2_kit.py` | add `mark`, `turn_since` after `prism` |
| `assets/art/source/Buildings/<id>/build.py` (both) | `door()`, constants, docstring |
| `…/<id>/model.blend` | rebuilt |
| `.claude/skills/cm2-modeling/SKILL.md` | kit table row: `K.mark()` / `K.turn_since(index, pivot, degrees, offset)` = turn shapes built since mark about Z |
| `assets/art/previews/Buildings/<id>{,_inside,_door}.png` | renders (`_door` new) |
| Phase B: `assets/art/rbxm/Buildings/<id>.rbxm`, `asset.json` | written by the owner's build |

## Data and config
Kit (exact):
```python
def mark():
    """Index of the next shape; hand it to turn_since."""
    return len(_shapes)


def turn_since(index, pivot, degrees, offset=(0.0, 0.0, 0.0)):
    """Turn the shapes built since mark() about Z through pivot (x, y) by degrees (CCW from above), then move by offset."""
    turn = (Matrix.Translation((pivot[0] + offset[0], pivot[1] + offset[1], offset[2]))
            @ Matrix.Rotation(math.radians(degrees), 4, "Z")
            @ Matrix.Translation((-pivot[0], -pivot[1], 0.0)))
    for _part, _key, obj in _shapes[index:]:
        obj.matrix_basis = turn @ obj.matrix_basis
```
| Model | Constants | Expected leaf after the turn (Blender) |
|---|---|---|
| AlpineHut | `LEAF_PIVOT = (5.52, -7.14)`, `LEAF_SHIFT = (0.0, 0.06, 0.0)`, `LEAF_TURN = 90` | x 5.50..6.30, y -7.08..-3.12, z 1.2..8.2 |
| MountainChalet | `LEAF_PIVOT = (-10.5, -8.65)`, `LEAF_SHIFT = (0.0, 0.6, 0.0)`, `LEAF_TURN = 90`, `LEAF_Z0 = 0.1` | x -10.50..-9.40, y -8.03..-4.07, z 0.1..8.2 |

## Steps (Phase A, now, in the worktree)
1. **Baseline:** HEAD files: `export`, `render`, `hq_views.py` (b) per id; copy `report.json` + PNGs to `<S>/hqdoor/<id>/before/`.
2. **Kit:** add the code above.
3. **AlpineHut `door()`**, order unchanged; turn = `K.turn_since(m, LEAF_PIVOT, LEAF_TURN, LEAF_SHIFT)`: mark before the planks, turn after them; DoorFrame not turned; mark before the crossbar, turn after the handle; Step not turned; mark before the wreath, turn after `H.bow`. Docstring "plank door with frame" → "plank door standing open (CM2-HQDOOR) with frame".
4. **MountainChalet `door()`:** mark right after `casing(...)`, turn right after `H.bow` (lanterns not turned). Planks: size z `z1 - LEAF_Z0`, centre z `(LEAF_Z0 + z1) / 2.0` (leaf reaches the floor at 0.06). Docstring "the plank door" → "the open plank door (CM2-HQDOOR)".
5. **Build, export, render** each id (`CM2_KIT_OK`, triangles and MeshParts = baseline). Then `hq_views.py` (`blender -b --factory-startup <blend> --python assets/art/source/Buildings/hq_views.py -- --out-dir <dir> --inside-cam … --inside-target …`) twice:
   - (a) inside, `<S>/hqdoor/<id>/inside/`: Alpine `0,-9.5,5.8` → `0.2,5.0,4.6`; Chalet `-0.75,-10.8,5.6` → `-1.5,6.0,3.0`.
   - (b) door, `<S>/hqdoor/<id>/door/`: Alpine `13.0,-16.0,6.0` → `6.5,-5.0,3.8`; Chalet `-2.5,-18.0,6.0` → `-9.8,-6.0,3.5`. Railing/balcony/awning hides over half the opening: rerun once with z + 2.0.
   - Pass (b): no planks across the opening, room visible, leaf with wreath at the hinge jamb, nothing through a wall.
6. **REPORTCHECK** (one-off lune script in `<S>`): new vs baseline `report.json`. Equal (1e-4): `colliders`, `attachments`, `size`, `bboxMin`, `bboxMax`, `triangles`, `objects` names and triangles. Object `center`/`size` may differ only for keys WoodWarm, BarkBrownShade, MetalDark, NeedleGreen, GoldAccent, RoofRed (Chalet also WoodWarmShade, NeedleGreenShade). Print `REPORTCHECK <id> ok|fail <reason>`; at most 2 fix rounds, then stop.
7. **Previews** (`assets/art/previews/Buildings/`): `preview_34.png` → `<id>.png`; (a) → `<id>_inside.png`; (b) → `<id>_door.png`.
8. **Checks:** `lune run tools/check.luau` (count = main); `lune run tests/tools/art_pipeline.luau` 0 failed (H1/H2); `rojo build default.project.json -o <S>/hqdoor/place.rbxlx` + `art.luau verify` 0 failed. No `upload`/`build`/`normalize`: `.rbxm` and `asset.json` stay v4.
9. Stage Phase A files by path. Reviewer commits to `wip/CM2-HQDOOR` (`art: HQ 3 and HQ 4 door leaf stands open, pre-upload (CM2-HQDOOR)`), pushes, then `git worktree remove`s this scratchpad worktree (so the owner's `worktree add` works).

## Phase B (after PC-60, modeler then reviewer)
1. `git pull`. **MESHCHECK** (one-off), main's vs new `.rbxm`: `Collider_*` names/Size/CFrame equal (1e-3); `ArtRoot` attachments equal; `ArtVersion` 5, `ArtSource` "blender"; visual MeshPart names equal, all `CanCollide == false`; at least one MeshId differs. Print `MESHCHECK <id> ok|fail`.
2. Step 8 checks again; new modelAssetIds into PROGRESS and MODEL_INTEGRATION line 68.
3. Playtest now (world wiring, test save): smoke, HOTFIX2 H1, H2, H5; at L3/L4 read back HQ MeshIds = `.rbxm` and colliders unchanged; restore the save. Look-check by the owner (world screenshots render black).
4. Merge into `main` (art files only) and push. Publication: owner.

## PC entry (reviewer adds it to main's "Für den Owner am PC")
```
### PC-60 HQ-3- und HQ-4-Tür offen: zwei Modelle hochladen (CM2-HQDOOR)
- Status: offen (nach dem Ad ab Do 2026-12-10 oder früher; Veröffentlichen entscheidest du)
- Art: zugriff
- Problem: Die Türen von Almhütte und Bergchalet stehen jetzt offen (`wip/CM2-HQDOOR`); ohne Upload bleibt die geschlossene Tür.
- Deine Schritte:
  1. PowerShell öffnen.
  2. `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git fetch origin; git worktree add .claude\worktrees\hqdoor wip/CM2-HQDOOR; cd .claude\worktrees\hqdoor; foreach ($b in "AlpineHut","MountainChalet") { lune run tools/art/art.luau build "Buildings/$b" }`
     Zweig schon ausgecheckt: in den Ordner wechseln, `git pull`, nur `foreach`.
  3. Im Chat: „PC-60 hochgeladen“ (bei Fehler die letzte Meldung dazu).
- Prüfen: beide `asset.json` mit neuer `modelAssetId`, `"version": 5`; beide `assets/art/rbxm/Buildings/*.rbxm` geändert.
- Blockiert: CM2-HQDOOR Phase B
- Danach: CM2-HQDOOR Phase B (MESHCHECK, Studio-Test, Merge nach `main`); du veröffentlichst.
- WIP-Branch: wip/CM2-HQDOOR
- Seit: 2026-12-06, planner
```

## Docs on main (reviewer, separate commit)
- `docs/CLAUDE_BACKLOG.md`: line 4 adds PC-60 under "whenever convenient"; PC-60 section after PC-53; 54p status "plan `docs/plans/CM2-HQDOOR.md`; Phase A on `wip/CM2-HQDOOR`; waits for PC-60".
- `docs/BACKLOG_INDEX.md` row 6b same status, plus its "Updated" line. `docs/PROGRESS.md` Phase A entry (REPORTCHECK lines, renders, checks). This plan.

## Acceptance
- Phase A: (b) renders pass ×2; REPORTCHECK ok ×2; CHECK PASS; art_pipeline 0 failed; verify 0 failed; nothing under `src/` changed (HqClearance, WorldService untouched).
- Phase B: MESHCHECK ok ×2; checks green; Studio smoke, H1, H2, H5 PASS; owner look-check.

## Out of scope
Door animation/prompts, HQ 1/2, colliders, porch, src, agent uploads, publishing.
