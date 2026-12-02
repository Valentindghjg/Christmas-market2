# CM2-BREAKART — Break area art: benches, stone-ring fire pit, better wood

Planner `planner` (Opus 5.5); (a) `modeler`, (b) later `implementer`. Everything is decided; if something is missing, stop and report.
**This run does part (a) only;** part (b) is for the code lane later.

## Goal
The break area shows a stone-ring fire pit with logs and embers, two plank benches and a log stool on a ground patch, instead of the white pad, grey disc and three logs.

## Source of truth
DECISION_LOG 2026-12-02 "break area art upgrade"; backlog CM2-BREAKART; before-shot `docs/art/owner-feedback/2026-12-02/05_layout_tile_break_area.webp`; MODEL_INTEGRATION "Asset pipeline (CM2-AP)"; `assets/art/README.md`; quality-reference README. `GameConfig.Staff.BreakArea` unchanged.

## Implementer tier
Tier: MODEL (part a). Reason: one original Blender model under `assets/art/**`, no code. Quality tier **A** (on every player's own lot, seen daily; ticket floor B, higher wins). Part (b): tier S (WorldService clone pattern; no save, money or remotes).

## Skill checks
- cm2-modeling: kit only, pattern of `tools/art/kit/examples/market_stall.py`; do not open `cm2_kit.py`.
- cm2-modeling: flat shading, 6-10 sides on round shapes, bevel 0.03-0.06 on wood; main key plus its `…Shade` key; no textures, text or logos; `K.seed` and plank `jitter` for a hand-built look.
- cm2-modeling: at most three build-render-compare rounds; report `CM2_KIT_OK` numbers and fixes per round.
- roblox-building: no gaps, floating parts or z-fighting (patch and hearth at different heights); scale vs a 5-stud player.
- Original geometry only; no Toolbox or third-party assets.
- roblox-lighting (part b): one PointLight only (Range 12, Brightness 1.2, as today); no extra lights in the model.

## Files (part a)
| File | New/Change | Purpose |
|---|---|---|
| `assets/art/source/Props/BreakCampfire/build.py` | New | kit build script |
| `assets/art/source/Props/BreakCampfire/model.blend` | New | built source (Compress) |
| `assets/art/source/Props/BreakCampfire/asset.json` | New | metadata |
| `assets/art/rbxm/Props/BreakCampfire.rbxm` | New | via `art.luau build` |
| `assets/art/previews/Props/BreakCampfire.png`, `BreakCampfire_front.png` | New | copies of `preview_34.png`, `preview_front.png` |
| `docs/PROGRESS.md`, own backlog/index line | Change | evidence, status |

## Data and config (part a)
`asset.json`: `schemaVersion` 1, `artPath` "Props/BreakCampfire", `displayName` "Break Campfire", `tier` "A", `version` 1, `maxTriangles` 2400, `maxMeshParts` 9, `requiredAttachments` ["Stool"], `upload` {} (only `art.luau build` fills it). Provenance (original, cm2 kit, 2026-12-02): in PROGRESS; `upload` is the asset.json record.

## Steps (part a)
Origin = pad centre at ground, front -Y, Z up. Footprint inside x, y in [-3.95, 3.95]. Stool on +Y = `Logs` 1; (b) turns the model by the `Stool` attachment, so handedness does not matter.
1. **Ground patch** `Ground__GrassDry`: irregular 12-sided slab, radii jittered 3.5-3.9 (`K.seed(17)`), top z 0.08, thickness 0.08, bevel 0.04. **Hearth** `Hearth__BarkBrownShade`: 10-sided disc r 1.3, top z 0.12. Four `SnowLump__SnowWhite` flattened lumps (r 0.3-0.45, height ≤ 0.25) on the patch rim at about 45°, 135°, 225°, 315°, not on any seat.
2. **Fire pit**: 10 stones on a ring of radius 1.5 around (0,0); each a 6-sided faceted chunk about 0.55 wide x 0.5 deep x 0.42 high, yaw facing the centre, small seeded size/tilt jitter (±10 %, ±8°), alternating `Stone__StoneGray` / `StoneShade__StoneGrayShade`; gaps ≤ 0.12.
3. **Logs**: 4 `FireLog__BarkBrown` cylinders (8 sides, r 0.14, length 1.5) in a teepee leaning in to meet about z 0.85 over the centre, at 0°, 90°, 180°, 270°; each outer end gets an end cap `LogEnd__WoodWarm` (r 0.11, depth 0.03).
4. **Embers** `Embers__LightWarm`: low faceted mound (8 sides, r 0.55, height 0.3) at the centre, base z 0.12. It must be the only `LightWarm` part (kit names the merged MeshPart `Embers`).
5. **Benches** at x = ±2.4, y 0, length along Y: seat of 3 planks `K.planks("BenchSeat", "WoodWarm", 3, size (1.1/3 - 0.05 wide, length 3.4, 0.16 thick), step across X, bevel 0.04, jitter 0.03)`, seat top z 1.3; two trestle legs per bench at y ±1.3 `BenchLeg__WoodWarmShade` (box 0.9 x 0.22 x 1.14, bevel 0.04) plus one stretcher `BenchLeg__WoodWarmShade` (box 0.14 x 2.4 x 0.14 at z 0.4). No backrest (rest points at r 3.6 stay free).
6. **Stool** at (0, +2.4): log stump `Stool__BarkBrown` (8 sides, r 0.55, height 1.05, bevel 0.04), top end grain `StoolTop__WoodWarm` (r 0.5, depth 0.05, top z 1.1) with one growth ring `StoolRing__WoodWarmShade` (r 0.3, depth 0.06).
7. **Colliders** (unrotated boxes): `K.collider("BenchLeft", (1.1, 3.4, 1.3), (-2.4, 0, 0.65))`, `BenchRight` mirrored at +2.4, `K.collider("Stool", (1.1, 1.1, 1.1), (0, 2.4, 0.55))`, `K.collider("FirePit", (3.6, 3.6, 0.5), (0, 0, 0.25))`. Ground, hearth, snow and embers do not collide (any collider turns mesh collision off).
8. **Attachment**: `K.attachment("Stool", (0, 2.4, 0))`.
9. End with `K.run(build, tier="A")` (merge by key: expect 9 MeshParts: GrassDry, BarkBrownShade, SnowWhite, StoneGray, StoneGrayShade, BarkBrown, WoodWarm, WoodWarmShade, LightWarm). Expect 1400-2000 triangles.
10. Build, `art.luau export Props/BreakCampfire`, `render Props/BreakCampfire`; compare `preview_34.png` with the quality-reference checklist (tier A: clear silhouette, 2-3 shape levels, readable planks and end grain).
11. **Upload**: `art.luau build Props/BreakCampfire`; without the PC-2 key report the upload BLOCKED (no Studio fallback in this lane). Copy the two previews to `assets/art/previews/Props/`.
12. **Integration checks**: `rojo build release.project.json -o release.rbxlx`, then `lune run tools/art/art.luau verify release.rbxlx` → 0 pending, 0 failed; then `lune run tools/check.luau` PASS.
13. **PROGRESS**: tris/MP, rounds and fixes, colliders and attachment from the `.rbxm`, provenance, before/after. Stage own files by path; no `src/`, other plans or other backlog lines.

## Tests (headless, part a)
None new; `art_pipeline.luau` and `art.luau verify` cover the contract.

## Acceptance (part a)
- All files above present; `CM2_KIT_OK` within 2400 / 9; `.rbxm` has MeshPart `Embers`, attachment `Stool`, four colliders; footprint within ±3.95.
- `art.luau verify` 0 pending 0 failed; `lune run tools/check.luau` PASS (count unchanged).

## Part (b) — code lane, tier S (NOT in this run)
Depends on (a) with its `.rbxm`. Files: `StaffNpcWorld.lua`, `tests/studio/Playtest/Steps/Staff.lua`, `docs/MODEL_INTEGRATION.md` (section "Break area art (CM2-BREAKART)": path, tier, `Embers`, `Stool`, fallback).
1. Require `ArtLibrary`. Move today's pad/ring/embers/seats code unchanged into `local function buildProcedural(model: Model, at, breakConfig): BasePart` (returns `Embers`), Fire and PointLight into `local function lightEmbers(embers: BasePart)` (values as today).
2. In `syncBreakArea`, after the attributes: `local template = ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), "Props/BreakCampfire")`. If a template, its descendant `Embers` (BasePart) and its `ArtRoot` attachment `Stool` exist: `art = ArtLibrary.prepareClone(template)`; move its children into `model` and set `model.PrimaryPart` to the moved `ArtRoot`; yaw `θ = atan2(w.X, w.Z) - atan2(s.X, s.Z)` with `s` = Stool attachment `Position`, `w = at(Logs[1], 0) - at(origin, 0)`; `model:PivotTo(CFrame.new(at(origin, 0)) * CFrame.Angles(0, θ, 0))`; every BasePart gets `Anchored = true`, `CanTouch = false`, `CollisionGroup = STRUCTURE_GROUP`; `lightEmbers(Embers)`; set attribute `BreakArt = true`. Otherwise `buildProcedural`. Name `BreakArea` and plot attributes stay.
3. Playtest step 45 `STAFF_BREAK`: with `BreakArt` true require `Embers`, `ArtRoot` and check the spot at `ArtRoot.Position`; else today's names and `Pad`.
4. Acceptance (b): checks PASS; Studio (batched queue): step 45 PASS with `BreakArt` true, staff resting, screenshot in PROGRESS.

## Out of scope
Break area config, staff pathing, `BreakAreaMode` preview, new palette keys, sound.
