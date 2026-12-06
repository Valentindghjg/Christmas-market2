# CM2-HOTFIX2 — Walk into the HQ hut (HQ 3 and HQ 4 doorways)

`planner-high` 2026-12-06, live hotfix during the ad (owner, verbatim: "eine wichtige sache bei dem headquarter 4 kann man nicht in die hutte die tur lasst sich nicht offnen"). Straight to `main` (= live update 2 code, 774ee063 + docs), one hotfix commit, no dependency on `wip/CM2-TREEICONS`. No schema/remote/money change, no upload, no new mechanic. Everything is decided; if something is missing, stop and report.

## Goal
At HQ 3 (Alpine Hut) and HQ 4 (Mountain Chalet) a player walks through the doorway into the room and reaches the desk computer from inside; HQ 1 and 2 stay as they are.

## Cause (found, with evidence)
There is no door mechanic anywhere (no door prompt in `src`; "door" in `src` is only the Advent calendar and NPC paths). HQ doors are drawn, not wired. Art with colliders keeps only its `Collider_*` boxes solid:
- `tools/art/lib/Normalize.luau:231` makes visuals non-colliding; `:243-250` adds solid invisible `Collider_*` Parts; `src/shared/ArtLibrary.lua:86-92` keeps that.
- `assets/art/source/Buildings/MountainChalet/build.py:417` `K.collider("Body", (2*BX, 2*BY, EAVE), (0, 0, EAVE/2))` is one **solid 26 x 18 x 13 box over the whole cabin**. CM2-HQART4 made the visuals hollow (door `:28`, interior `:382`) but froze the solid collider (`docs/plans/CM2-HQART4.md:19`).
- Same at HQ 3: `assets/art/source/Buildings/AlpineHut/build.py:281` `K.collider("Body", ...)` is a solid 22.8 x 14.8 x 7.3 box (z 1.2..8.5), door drawn at `:23`/`:164`. Same bug, fixed here too.
- HQ 1 (`SalesTent`) and HQ 2 (`TimberPavilion`) have only posts, rails, back wall, counter and desk colliders (`assets/art/_build/Buildings/*/report.json`), so their front is open: not affected.
- Side effect at HQ 4: the computer prompt (reach 14, `src/server/Services/WorldService.lua:647`) is about 15.2 from the nearest outside spot.

## Implementer tier
Tier: M. Reason: collider data, offline re-normalize, guard tests and (Amendment 1) a world-wiring guard; no save/money/remote work.

## Skill checks
- collaboration-mode: hotfix scope only; no new mechanic; record decisions in PROGRESS.
- building: player about 5 studs, door gap at least 4 wide x 7 high; walls stay closed elsewhere (no escape through windows or the hatch).
- building: collision set explicitly: visuals non-colliding, `Collider_*` boxes solid, anchored, unrotated.
- cm2-modeling: `K.collider` boxes are axis-aligned, names unique; attachments and visual objects unchanged; Blender (x, y, z) = Roblox (-X, Z, Y).
- source of truth: Rojo plus this repository; no Studio-only edit; no upload (the existing `raw.rbxm` keeps the mesh IDs).
- tooling: stylua/selene cover `tests/tools`; tests offline and deterministic.
- evidence: never claim a Studio step that was not run.

## Files
| File | Change |
|---|---|
| `assets/art/source/Buildings/MountainChalet/build.py` | replace the `Body` collider (`:417`), docstring line on frozen colliders |
| `assets/art/source/Buildings/AlpineHut/build.py` | replace the `Body` collider (`:281`) |
| `assets/art/source/Buildings/{MountainChalet,AlpineHut}/model.blend` | rebuilt by Blender (Step 2) |
| `assets/art/rbxm/Buildings/{MountainChalet,AlpineHut}.rbxm` | re-normalized (Step 4) |
| `tests/tools/art_pipeline.luau` | tests H1, H2 |
| `docs/PROGRESS.md` | entry |

Not changed: `asset.json` (version 4 stays; the version only rises on upload, `tools/art/art.luau:261`), attachments, visuals, previews.

## Data and config
**HQ 4 MountainChalet** (`build()`), Blender `K.collider(name, size, loc)`; keep `Balcony` and `Sill` unchanged; delete `Body`.

| Name | size (x, y, z) | loc (x, y, z) | Roblox centre / size (report) |
|---|---|---|---|
| WallBack | (26.0, 1.0, 13.0) | (0, 8.5, 6.5) | (0, 6.5, 8.5) / (26, 13, 1) |
| WallL | (1.0, 16.0, 13.0) | (-12.5, 0, 6.5) | (12.5, 6.5, 0) / (1, 13, 16) |
| WallR | (1.0, 16.0, 13.0) | (12.5, 0, 6.5) | (-12.5, 6.5, 0) / (1, 13, 16) |
| FrontA | (2.5, 1.0, 13.0) | (-11.75, -8.5, 6.5) | (11.75, 6.5, -8.5) / (2.5, 13, 1) |
| FrontB | (19.5, 1.0, 13.0) | (3.25, -8.5, 6.5) | (-3.25, 6.5, -8.5) / (19.5, 13, 1) |
| Lintel | (4.0, 1.0, 4.8) | (-8.5, -8.5, 10.6) | (8.5, 10.6, -8.5) / (4, 4.8, 1) |
| Desk | (7.0, 0.9, 3.2) | (0, 6.0, 1.6) | (0, 1.6, 6.0) / (7, 3.2, 0.9) |
| Fireplace | (3.4, 1.2, 4.0) | (-8.0, 7.9, 2.0) | (8.0, 2.0, 7.9) / (3.4, 4, 1.2) |

Door gap Blender x -10.5..-6.5 (Roblox x 6.5..10.5), z 0..8.2; walk plane stays the lot ground (z 0, as on the porch today; no floor collider).

**HQ 3 AlpineHut** (`build()`); keep `Base` and `Step` unchanged; delete `Body`.

| Name | size (x, y, z) | loc (x, y, z) | Roblox centre / size (report) |
|---|---|---|---|
| WallBack | (22.8, 0.6, 7.3) | (0, 7.1, 4.85) | (0, 4.85, 7.1) / (22.8, 7.3, 0.6) |
| WallL | (0.6, 13.6, 7.3) | (-11.1, 0, 4.85) | (11.1, 4.85, 0) / (0.6, 7.3, 13.6) |
| WallR | (0.6, 13.6, 7.3) | (11.1, 0, 4.85) | (-11.1, 4.85, 0) / (0.6, 7.3, 13.6) |
| FrontA | (16.9, 0.6, 7.3) | (-2.95, -7.1, 4.85) | (2.95, 4.85, -7.1) / (16.9, 7.3, 0.6) |
| FrontB | (1.9, 0.6, 7.3) | (10.45, -7.1, 4.85) | (-10.45, 4.85, -7.1) / (1.9, 7.3, 0.6) |
| Lintel | (4.0, 0.6, 0.3) | (7.5, -7.1, 8.35) | (-7.5, 8.35, -7.1) / (4, 0.3, 0.6) |
| Desk | (7.0, 0.9, 3.2) | (0, 5.0, 2.8) | (0, 2.8, 5.0) / (7, 3.2, 0.9) |

Door gap Blender x 5.5..9.5 (Roblox x -9.5..-5.5), z 1.2..8.2 on the `Base` floor (top 1.2), reached over `Step` (top 0.7). The hatch stays closed by `FrontA`.

Literals or module constants; report values equal the table to 1e-3. Comment above the colliders in both files: `# CM2-HOTFIX2: hollow walls with a door gap (was one solid Body box)`. Chalet docstring: replace "COL_Body, COL_Balcony, COL_Sill and" by "COL_Balcony, COL_Sill (CM2-HOTFIX2: COL_Body became hollow wall colliders) and".

## Steps
1. **Baseline** (scratchpad `<S>` = the session scratchpad): copy `assets/art/_build/Buildings/{MountainChalet,AlpineHut}/report.json` and `raw.rbxm` and `git show HEAD:assets/art/rbxm/Buildings/<id>.rbxm` to `<S>/hotfix2/<id>/`. If a `raw.rbxm` is missing, use the fallback in Step 4.
2. **Build** each: `blender -b --factory-startup --python assets/art/source/Buildings/<id>/build.py -- --out assets/art/source/Buildings/<id>/model.blend` (Blender path from `lune run tools/art/art.luau doctor`). Expect `CM2_KIT_OK`.
3. **Export** each: `lune run tools/art/art.luau export Buildings/<id>`. Then compare the new `report.json` with the baseline: `objects`, `attachments`, `size`, `bboxMin`, `bboxMax`, `triangles` must be equal (numbers to 1e-4); only `colliders` differ and equal the tables. If anything else differs: stop, restore both `model.blend` from git, and use the fallback in Step 4 (report it).
4. **Normalize** each (no upload): `lune run tools/art/art.luau normalize Buildings/<id>` (uses the existing `_build/.../raw.rbxm`). **Fallback** (raw missing or Step 3 mismatch): keep the baseline `report.json`, replace only its `colliders` array by the table's Roblox values, then normalize with that report; record in PROGRESS that `model.blend` was not rebuilt.
5. **Mesh check** (one-off lune script in `<S>`, not committed): for each id, load the HEAD and the new `.rbxm`; every non-`Collider_` BasePart matches by name with equal `MeshId`/`MeshContent`, `Size` and `CFrame` (1e-3), `CanCollide == false`; the `Collider_*` set is exactly the table plus the kept ones; attachments under `ArtRoot` equal; attributes `ArtVersion` 4, `ArtSource` "blender". Print one line per id: `MESHCHECK <id> ok|fail <reason>`.
6. **Tests** H1 and H2 in `tests/tools/art_pipeline.luau` (below), placed after the last `test(...)` and before the Blender-gated block.
7. **Checks**: `lune run tools/check.luau`; `lune run tests/tools/art_pipeline.luau`; `rojo build default.project.json -o <S>/hotfix2/place.rbxlx` then `lune run tools/art/art.luau verify <S>/hotfix2/place.rbxlx` (0 failed).
8. **PROGRESS** entry: cause, colliders, MESHCHECK lines, check summaries, Studio results, note "door leaf drawn closed; players pass through it (open look needs an upload, follow-up)". Stage only the files in the table by path; never stage owner files (`docs/.obsidian/app.json`, `.claude/launch.json`, `.mcp.json`, `.agents/`, `.codex/`, `AGENTS.md`, `assets/store/`, `assets/ui/raw/`, dot-folders).

## Tests (headless)
In `tests/tools/art_pipeline.luau`, constants with comments: `HQ_IDS = { "SalesTent", "TimberPavilion", "AlpineHut", "MountainChalet" }` (mirrors `GameConfig.Progression.HQ.tiers`), `PROMPT_REACH = 14` (`GameConfig.Customers.InteractDistance - 2`), `BODY = Vector3(2, 5, 1)` (player box), `MAX_STEP = 1.0`. Load `assets/art/rbxm/Buildings/<id>.rbxm` with `roblox.deserializeModel`; colliders = BaseParts named `Collider_*` (axis-aligned: min/max from `CFrame.Position ± Size/2`); attachments under `ArtRoot` by name (`CFrame.Position`).

Sweep (helper `walkIn(colliders, entrance)`): samples `p = entrance + (0, 0, t)` for `t` from -3 to 6 step 0.25 (model front is -Z, so +Z is inward). `prevFloor = 0`. Per sample, candidates = colliders whose XZ rectangle overlaps the box `p.x ± 1, p.z ± 0.5` by more than 1e-3. `floor = max(0, top of candidates with top <= prevFloor + MAX_STEP)`. Blocked when a candidate has `top > floor + 0.01` and `bottom < floor + 5`. Returns `ok, failT, endFloor`.

| Test name | Asserts |
|---|---|
| `H1 every HQ tier has a walkable doorway into its room (CM2-HOTFIX2)` | for each id: `Entrance` exists; `walkIn` ok (message names id, failing `t` and the blocking collider); no `Collider_Body` on AlpineHut and MountainChalet |
| `H2 the HQ computer is in reach from inside (CM2-HOTFIX2)` | for each id: `Computer` exists; distance from `(entrance.x, endFloor + 3, entrance.z + 6)` to `Computer` <= `PROMPT_REACH` |

Guard: H1 fails on HEAD's `.rbxm` for HQ 3 and 4. Expected: art pipeline summary = previous run count + 2, 0 failed; `check.luau` headless count unchanged.

## Playtest (Studio, via playtester; now, world wiring)
Rojo serve on this tree, Play solo, a save active. `hook = game.ServerStorage.StudioTestHook`.
0. `hook:Invoke("runPlaytest", { mode = "smoke" })`: all PASS (wait for `ServerStorage` attribute `PlaytestStatus` to end).
For each level L in 4, 3, 2, 1 (H1 = L4, H2 = L3, H3 = L2, H4 = L1):
1. `hook:Invoke("setProgression", { userId = player.UserId, hqLevel = L, lotExpansion = ({1, 1, 3, 5})[L] })` → `ok`. HQ = plot Model named `player:GetAttribute("PlotId")` (found as `plotFolder` in `tests/studio/Playtest/Steps/LotArt.lua`), child `StarterSalesTent`; its `HqLevel` = L, `HqArtMode` = "Art".
2. `e` = `Entrance` attachment `WorldPosition`; `look` = HQ `GetPivot().LookVector` (out of the front). Put the character at `e + look * 4 + (0, 3, 0)`, then `Humanoid:MoveTo(e - look * 6)` (L1: `- look * 5`), wait for `MoveToFinished` (8 s timeout). Expected: reached, final root within 2 studs (XZ) of the target, inside the walls. At L4 also MCP screenshot from inside facing the desk.
3. At L3 and L4 from that inside spot: `ComputerPrompt` within its `MaxActivationDistance` (14) of the root and shown; triggering it opens the computer UI as usual.
4. Back out: `MoveTo(e + look * 4)` → reached (L3: over Step and Base).
H5. Inside at L4, `setProgression { hqLevel = 3 }` → within 10 s `MoveTo` to the new `e + look * 4` reaches it (the player is not stuck).
Finally `setProgression` back to the save's original values (read `hqLevel` and `lotExpansion` first with `hook:Invoke("snapshot", player.UserId)`; record them in the report). Use a test save, not a real player's live save.
Report H1-H5 PASS/FAIL with readback positions.

## Acceptance
- Checks: `lune run tools/check.luau` CHECK PASS with the same test count as `main` before; `lune run tests/tools/art_pipeline.luau` 0 failed (+2 tests); `art.luau verify` 0 failed; MESHCHECK ok for both ids.
- Studio: smoke PASS; H1 (HQ 4: in through the door, computer usable inside), H2 (HQ 3 same), H3-H4 (HQ 2 and 1 enterable as before), H5 PASS.
- One commit on `main` `fix: walk into the HQ 3 and HQ 4 huts, hollow wall colliders (CM2-HOTFIX2)`, pushed; ready for the owner's publish tonight.

## Out of scope
- A visually open door leaf (needs a mesh upload); follow-up `CM2-HQDOOR` after the ad.
- HQ 4 porch/threshold colliders, door prompts or animations, HQ 1-2 changes.

## Amendment 1 — no fling when the HQ is rebuilt around the player (2026-12-06)
Owner live: buying Pavilion → Alpine Hut flung the character into the sky (clip 97.5-100 s); it died and respawned at the entrance. Tier stays **M**.

**Cause.** The Lot Manager opens from the HQ computer, so the buyer stands at the desk. `WorldService.applyHQVisual` (`src/server/Services/WorldService.lua:885-903`) destroys the old HQ (`:893`) and builds the next tier on the same footprint (`:895-896`; called on purchase `src/server/main.server.lua:866` and HQ move `:828`) ignoring characters. HQ 3's solid `Collider_Body` (AlpineHut `build.py:281`) appears around the player; depenetration flings him out of the world; `main.server.lua:1814-1819` respawns him at `EntranceSpawn`. Hollow colliders fix the desk spot, but a wall, desk or a moved HQ can still land on a player, so a guard is added.

**Daily window: intended, no change.** "Come back tomorrow!" opens once per session on the first Roblox menu open (`src/client/ReturnHooks.client.lua:92-94`, `src/client/ReturnPanel.lua:220-244`, CM2-ONB5); the owner opened the menu to reset (clip 103-105 s).

**Files (add).** `src/shared/HqClearance.lua` (new), `src/server/Services/WorldService.lua`, `tests/studio/Cases/HqClearance_Test.lua` (new), `tests/headless/run.luau` (register `HqClearance = "src/shared/HqClearance.lua", -- CM2-HOTFIX2` after `HqMove`).

**`HqClearance`** (`--!strict`, pure): `HALF_WIDTH = 1.0`, `HEIGHT = 5.0`, `MAX_STEP = 1.0`, `EXIT_OUT = 4.0`, `EXIT_RISE = 3.0`, `RESTORE_SECONDS = 0.5`; `blocks(lx, ly, lz, sx, sy, sz): boolean` = `|lx| < sx/2 + HALF_WIDTH and |lz| < sz/2 + HALF_WIDTH and sy/2 - ly > MAX_STEP and -sy/2 - ly < HEIGHT` (l = feet in the part's object space, s = part size).

**`WorldService`**: local `clearHqForCharacters(plot, model)`, called right after `model:PivotTo(...)` (`:896`):
1. `solids` = BasePart descendants with `CanCollide == true`; set them `false`.
2. `look` = pivot LookVector, Y = 0, unit. `base` = `Entrance` attachment `WorldPosition`, else `pivot.Position + look * max(size.X, size.Z) / 2` (`GetBoundingBox`). `exit = Vector3(base.X, lotTop(plot) + EXIT_RISE, base.Z) + look * EXIT_OUT`; `target = CFrame.lookAt(exit, exit - look)`.
3. Each player with a root and a living Humanoid: `feet = root.Position - (0, HipHeight + root.Size.Y / 2, 0)`; if `blocks` for any solid: `root.AssemblyLinearVelocity = Vector3.zero`, `character:PivotTo(target)`, attribute `HqCleared` += 1.
4. `task.delay(RESTORE_SECONDS)`: `CanCollide = true` on each solid still parented.

**Headless** (`HqClearance_Test.lua`, 5 tests): old AlpineHut Body (22.8, 7.3, 14.8) feet (0, -4.25, 0) → true; Base (24, 1.2, 16) feet (0, 0.6, 0) → false; Desk (7, 3.2, 0.9) feet (0, -1.6, -1.2) → true and (0, -1.6, -1.6) → false; feet above a wall top → false; constants as above. `check.luau` count = baseline + 5.

**Studio** (after the running playtest; test save, restore after). Before each: note `player.Character`. Pass = within 3 s same character, Health = MaxHealth, root Y in `lotTop + 2 .. + 6`, no `blocks` against the new solids.
- A1: HQ 2, stand at `ComputerSpot` + look × 2, `setProgression` 2 → 3. A2: same at 3 → 4.
- A3: HQ 2, stand at HQ pivot `* (11.1, 3, 0)` (HQ 3 side wall line), set 3 → `HqCleared` = 1, at the exit point.
- A4: one real Lot Manager Buy 2 → 3 at the desk (requirements and cash via `setProgression`) → as A1, cash −28,000.
- A5: `ReturnUI.ReturnPanel.Visible` false through A1-A4.
Commit title: `fix: walk into HQ 3/4, no fling on HQ rebuild (CM2-HOTFIX2)`.
