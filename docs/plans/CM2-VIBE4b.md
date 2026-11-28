# CM2-VIBE4b — UI v2 assets: Figma PNGs, Open Cloud upload, `UiAssets`

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed and committed by: `reviewer`. Part 2 of 7 of CM2-VIBE4 (a kit → b assets → c skin kit → d windows and icons → e HUD → f placement bars → g window contents). Worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`. Replaces the earlier "icons drawn in code" plan.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The 54 owner-approved v2 images (9-slice skins, snow and garland tiles, 34 icons) live in the repo with provenance, are uploaded reproducibly through Open Cloud as Decals, resolved to Image IDs and written as numbers into one generated shared module. Nothing on screen changes yet; with ID 0 every later part falls back to the flat code look.

## Source of truth
Owner chat 2026-11-28: v2 Figma design approved ("perfekt, ein Meisterwerk"), look "exactly from Figma, in very high quality". Staging copy of the export: `docs/plans/CM2-VIBE4-ui-v2/` (`png/` 54 files, `manifest.json`, `crop_sheet.py`, `ui_v2_spec.md`, `ui_v2_svgs.js`). Manifest entry: `name, file, logicalSize[2], pixelSize[2], tint, sliceCenterPx[4]? (x0,y0,x1,y1), sliceScale? (0.25), tileSizeLogical[2]?`; top level `source`, `scale = 4`. No Studio and no Studio MCP before the branch merges (another session uses Studio).

## Implementer tier
Tier: M. Reason: Open Cloud tooling with a two-step upload, idempotency records and a code generator; no game money, saves or remotes.

## Skill checks
- cloud: API key only from `ROBLOX_OPEN_CLOUD_API_KEY`, only in request headers, scrubbed from every printed detail (reuse `clip`).
- cloud: poll the operation; 429 honours `Retry-After`; a transport error after POST is ambiguous: never retry it, record nothing, report `ART_UPLOAD_AMBIGUOUS`.
- cloud: idempotent: a piece whose sha256 matches `uploads.json` is never uploaded again (unless `--force`).
- tooling: generated file is deterministic (sorted names, fixed formatting); `stylua --check` passes on it.
- luau: `UiAssets` is pure data plus one function (no `game`), so Lune and Studio both require it; IDs are numbers.
- licence: provenance recorded (our own Figma design, no third-party, Toolbox or AI-service art).

## Files
| File | New/Change | Purpose |
|---|---|---|
| assets/ui/png/*.png, assets/ui/manifest.json | New (move from staging) | the 54 images and manifest, unchanged bytes |
| assets/ui/src/crop_sheet.py, ui_v2_spec.md, ui_v2_svgs.js | New (move) | provenance and design spec |
| assets/ui/README.md | New | provenance and how to regenerate |
| assets/ui/uploads.json | New (generated) | upload records |
| tools/art/lib/OpenCloud.luau | Change | file kind parameter, `imageIdFromDecal` |
| tools/ui/ui_assets.luau | New | `check`, `upload`, `generate`, `status` |
| src/shared/UiAssets.lua | New (generated) | IDs and slice data |
| tests/tools/ui_assets.luau | New | tool tests with fake HTTP |
| tests/studio/Cases/UiAssets_Test.lua, tests/headless/run.luau | New / Change | module test; register `UiAssets = "src/shared/UiAssets.lua"` |
| docs/PRODUCT_SPEC.md | Change (reviewer) | step 8 |

After the move delete `docs/plans/CM2-VIBE4-ui-v2/` (it was only staging).

## Data and config
- `uploads.json`: `{ "<name>": { "sha256": hex, "decalId": "<digits>", "imageId": "<digits>" | null, "uploadedAt": ISO-8601 UTC } }`, keys sorted.
- Required names (the tool and `UiAssets_Test` both check them): `btn_primary, btn_primary_pressed, btn_secondary, btn_secondary_pressed, btn_close, btn_disabled, card_lip, card_lip_active, card_sand_lip, well_sand, pill_lip, badge_white, badge_round_white, plaque, window_frame, window_shadow, snow_tile, snow_end_left, snow_end_right, garland_tile` plus `icon_<k>` for the 34 keys of `ICONS` in `ui_v2_svgs.js`.
- Display name of each upload: `CM2 UI <name>`; description `Christmas Tree Village UI v2: <name>`.

## Steps
1. Move the staging files to the paths above (bytes unchanged).
2. `OpenCloud.upload(deps, session, artPath, displayName, bytes, kind?)`: `kind = { assetType: string, fileName: string, contentType: string }?`, default `{ "Model", "model.fbx", "model/fbx" }` (existing callers unchanged). The multipart part uses `kind.fileName` and `kind.contentType`; the request JSON uses `kind.assetType`. Description stays a parameter-free string built from `artPath`.
3. `OpenCloud.imageIdFromDecal(body: string): string?`: the first match of `asset/%?id=(%d+)`, else of `rbxassetid://(%d+)`, else nil (works on XML and binary rbxm bodies).
4. `tools/ui/ui_assets.luau` (`lune run tools/ui/ui_assets.luau <cmd>`):
   - `check`: every required name is in the manifest; every file exists; its PNG header (bytes 17–24, big-endian width and height) equals `pixelSize`; `pixelSize == logicalSize × scale`; a slice rect lies inside the image; exit 1 with `UI_ASSET_MISSING <name>` or `UI_ASSET_BAD <name> <why>`.
   - `upload [--force]`: runs `check`, then per piece in name order: sha256 (`serde.hash("sha256", bytes)`) equals the record and `--force` absent → skip; else upload as `{ "Decal", <file>, "image/png" }`, then `OpenCloud.download` the decal id and `imageIdFromDecal`; write the record (imageId null when not resolved) and save `uploads.json` after every piece, so a stopped run resumes. Wait `Config.RATE_LIMIT_WAIT` seconds between uploads. Missing key or creator → exit 2 with `NO_KEY_MESSAGE` text.
   - `generate`: writes `src/shared/UiAssets.lua` from manifest + records (missing record or null imageId → id 0).
   - `status`: per piece with an imageId, GET `Config.DELIVERY_URL .. imageId`; print `ok` (200) or `pending <status>`; prints a summary line, exit 0.
5. Generated `UiAssets.lua` layout:
   - Header comment "GENERATED by tools/ui/ui_assets.luau generate; do not edit"; `--!strict`.
   - `export type Piece = { id: number, size: { number }, slice: { number }?, tile: { number }?, tint: boolean }`.
   - `UiAssets.Scale = 4`, `UiAssets.Enabled = true` (kill switch: false makes every screen use the flat look).
   - `UiAssets.Pieces = { name = { id = <n>, size = { w, h }, slice = { x0, y0, x1, y1 }, tile = { w, h }, tint = <bool> }, … }` sorted by name; `slice`/`tile` omitted when absent.
   - `function UiAssets.content(name: string): string?` → nil when not Enabled, unknown or id 0; else `"rbxassetid://" .. string.format("%d", id)`.
6. Run on this PC: `check`, `upload`, `generate`, `status`; commit `uploads.json` and the generated module. Without a key: generate with zeros, record the blocker in the report; the game still ships (flat look).
7. `assets/ui/README.md`: source line from the manifest; owner approval 2026-11-28; our own design drawn for the owner in Figma, no third-party, Toolbox or AI-generated art; files are 4× exports with true alpha made by `src/crop_sheet.py`; upload and regenerate commands; "the game never shows a blank control: pending or rejected images fall back to the code look (CM2-VIBE4c)".
8. PRODUCT_SPEC "UI look" (reviewer): replace the VIBE4a cream/beige bullet's last clause "our own line icons drawn in code (CM2-VIBE4b)" with "festive v2 (owner 2026-11-28): wood-framed windows with snow caps and garlands, chunky buttons with a lip, FredokaOne, our own Figma-made images uploaded as Decals (CM2-VIBE4b), with a flat code fallback"; in "Vibe pass" item (5) replace "(no Figma, Firefly or other AI image service; no uploads)" with "(our own Figma design, owner-approved 2026-11-28; no AI image service)".

## Tests
| Test case file | Test name | Asserts |
|---|---|---|
| tests/tools/ui_assets.luau | decal multipart | fake request sees `assetType "Decal"`, `filename="btn_primary.png"`, `Content-Type: image/png` |
| tests/tools/ui_assets.luau | image id from decal | XML body `…asset/?id=123…` → "123"; `rbxassetid://45` → "45"; no match → nil |
| tests/tools/ui_assets.luau | upload is idempotent | second run with the same sha makes 0 requests |
| tests/tools/ui_assets.luau | ambiguous upload is not recorded | request returns nil → no record, code `ART_UPLOAD_AMBIGUOUS` |
| tests/tools/ui_assets.luau | generate is deterministic | two runs produce identical text; null imageId → `id = 0` |
| UiAssets_Test | required pieces | every required name present; ids integers ≥ 0; icons `tint == true`, size 32×32 |
| UiAssets_Test | slices fit | slice inside `size × Scale`; x0 ≤ x1, y0 ≤ y1 |
| UiAssets_Test | content | id 0 → nil; a piece `zz_test = { id = 7, size = { 1, 1 }, tint = false }` inserted into `Pieces` for the test (removed after) → "rbxassetid://7"; Enabled false → nil |
| tests/tools/art_pipeline.luau | existing | PASS unchanged (Model default) |

## Playtest (Studio, via playtester)
None (no runtime change). Queued for CM2-RC5 with part c.

## Acceptance
- Standard checks; headless count = previous + 3; `lune run tests/tools/ui_assets.luau` and `art_pipeline.luau` PASS; `ui_scan` 0; `rojo build`.
- `lune run tools/ui/ui_assets.luau check` exit 0; `status` output in the report (count ok / pending).
- No `rbxassetid` in `src/client`; no Studio use.

## Out of scope
Using the images (c–g); Studio upload paths.
