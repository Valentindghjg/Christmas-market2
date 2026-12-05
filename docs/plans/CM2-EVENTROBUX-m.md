# CM2-EVENTROBUX-m — 9 event tree models (Candlelight, Starlight, Snowberry)

Planner Opus 5.5; modeler; reviewer commits. Everything is decided; anything missing: stop and report.

## Goal
`Trees/{CandlelightFir,StarlightSpruce,SnowberryPine}/{Small,Medium,Large}` as source, `.blend`, preview; unwired. RC10 only if uploaded (PC-54) before the freeze Sun 12:00 CET.

## Source of truth
`CM2-EVENTROBUX.md` E6 + sub-task -m; pattern `CM2-FIRSMALL-B.md`; MODEL_INTEGRATION 55/182. Branch `wip/CM2-EVENTROBUX`; offline (Blender, `art.luau`, `check.luau`), no key, upload or Studio.

## Implementer tier
Tier: MODEL. Reason: 9 tree models, builder and palette data only. Quality tier **A** (trees for sale).

## Skill checks
- cm2-modeling: `build.py` + `K.run(..., tier="A")`; `CM2_KIT_OK` line; `export`, `render`, judge `preview_34.png`; at most 3 render rounds per species.
- Low-poly flat, merge by key; `ATT_TreeBase` (0,0,0), one unrotated `COL_Tree`, inside H and 1.1 R.
- Original kit geometry only; no Toolbox, generated or imported meshes; provenance recorded.
- Neon only `LightWarm`; no light objects, no animation (static).
- Overrun after the fallback or visual doubt: stop and report; never raise limits.

## Files
| File | Change |
|---|---|
| `assets/art/source/Trees/tree_common.py` | Step 1 |
| `src/shared/ArtPalette.lua` | 7 keys, block `-- Event trees (CM2-EVENTROBUX-m)` after `NeedleLushAtlasShade` |
| `assets/art/source/Trees/<Species>/<Size>/{build.py,asset.json,model.blend}` | New (9 each) |
| `assets/art/previews/Trees/<Species>/<Size>.png` | New (9) |
| `docs/MODEL_INTEGRATION.md` | lines 55 and 182 (Step 5) |

Not touched: other species, `rbxm/**`, `tests/**`, other `src/**`, backlog.

## Data and config
Envelope: `SPECIAL_SIZES` (H/R 6.24/2.02, 8.32/2.66, 10.4/3.3). Budget all 9: 1600 tris, 7 MeshParts. Expected MeshParts: Candle 7, Starlight 7, Snowberry 6.

Palette (all `SmoothPlastic`): `NeedleLushCandle` {30,94,56}, `NeedleLushCandleShade` {18,64,38}, `NeedleLushStar` {40,108,128}, `NeedleLushStarShade` {24,74,96}, `NeedleLushSnowberry` {84,126,70}, `NeedleLushSnowberryShade` {56,92,48}, `SnowberryWhite` {252,238,242}. Reused: `FabricCream`, `GoldAccent`, `LightWarm` (Neon), `SnowWhite`, bark keys.

`SPECIES` entries (all `"r": "abs"`, `"tiers": {"Small": 8, "Medium": 9, "Large": 10}`, `"special": True`, `"trunk_top": None`):

| Key | CandlelightFir | StarlightSpruce | SnowberryPine |
|---|---|---|---|
| needle / core | NeedleLushCandle(+Shade) | NeedleLushStar(+Shade) | NeedleLushSnowberry(+Shade) |
| t / taper / hf | 0.10 / 0.80 / 0.34 | 0.08 / 0.86 / 0.32 | 0.10 / 0.70 / 0.36 |
| p / inner / droop | 9 / 0.80 / 0.04 | 10 / 0.84 / -0.04 | 7 / 0.72 / 0.10 |
| snow / leader | 0.22 / 0.10 | 0.28 / 0.10 | 0.50 / 0.06 |
| extra | – | – | `"profile": 1.3` |
| accent | `"candles"` | `"stars+topper"` | `"pearls"` |
| seed (model seeds) | 1919 (1919-1921) | 2020 (2020-2022) | 2121 (2121-2123) |

Seeds free on origin/main and all origin/wip/*.

## Steps
1. `tree_common.py` (older trees must stay identical):
   - Constants: `ACCENT_COUNTS = (2, 2, 2, 2, 1, 1, 1)` (per tier, bottom first, tiers 1-7); `CANDLE_R 0.07`, `CANDLE_H 0.32`, `CANDLE_INSET 0.30`, `FLAME_R 0.055`, `FLAME_H 0.16`; `STAR_SIZE 0.36`, `STAR_THICK 0.10`, `STAR_INSET 0.28`, `SPARKLE_R 0.07`, `SPARKLE_INSET 0.22`; `PEARL_INSET 0.12`, `PEARL_LIFT = -1.2 * BERRY_R`.
   - `_star(part, centre, size, thick, yaw=0.0)`: the body of `_topper` with local offsets (dx, dy) rotated by yaw (x = cx + dx cos - dy sin, y = cy + dx sin + dy cos), key `GoldAccent`; `_topper(centre)` = `_star("Topper", centre, TOPPER_SIZE, TOPPER_THICK)`.
   - `_clusters(tiers, p, counts)`: yields `(i, angle)` with the berry loop's golden-angle point choice; the `berries` branch uses it unchanged (`RoofRed`, `BERRY_CLUSTERS`, inset 0.32, lift `BERRY_R * 0.7`).
   - `candles`: per `(i, angle)` of `ACCENT_COUNTS`: `b = _ridge_point(tier, R_i - CANDLE_INSET, angle, 0)`; `K.cylinder("Candles", "FabricCream", CANDLE_R, CANDLE_H, (bx, by, bz + CANDLE_H/2), verts=6)`; `K.cone("Flames", "LightWarm", FLAME_R, 0.0, FLAME_H, (bx, by, bz + CANDLE_H + FLAME_H/2), verts=4)`.
   - `stars`: per `(i, angle)` of `ACCENT_COUNTS`: `_star("Stars", _ridge_point(tier, R_i - STAR_INSET, angle, STAR_SIZE/2), STAR_SIZE, STAR_THICK, angle + pi/2)` (faces outward). Sparkles: for i in `range(n - 2)`: angle = twist + ((5*i + p//2) % p) * 2pi/p; `K.ball("Sparkles", "LightWarm", SPARKLE_R, _ridge_point(tier, R_i - SPARKLE_INSET, angle, SPARKLE_R), detail=0)`. Topper via `"topper"` as today.
   - `pearls`: the `berries` cluster shape (3 balls, same offsets) with key `SnowberryWhite`, `BERRY_CLUSTERS`, inset `PEARL_INSET`, lift `PEARL_LIFT` (hang under the point tips, below the snow).
2. Per model: `build.py` = `FrostcrownFir/<Size>/build.py`, species and task ID swapped; `asset.json` as Frostcrown's (`displayName` "Candlelight Fir Small" etc., `version` 1, 1600/7), no `upload` block.
3. `blender -b --factory-startup --python <build.py> -- --out <dir>/model.blend` for each; `CM2_KIT_OK` within budget. Over budget: set that species' counts to `(2, 2, 1, 1, 1, 1, 1)` (pearls `(2, 2, 1, 1, 1, 1)`) once; still over: stop and report.
4. `lune run tools/art/art.luau export <artPath>`, then `render <artPath>`; copy `preview_34.png` to the preview path. Look rules (fail = adjust only the accent constants above, max 3 rounds):
   - Candlelight: deep green fir, light snow, cream candles upright on the tier tips with warm glowing flame tips on every lower tier; no topper.
   - Starlight: slim teal spruce, tips up, small gold stars facing out on the lower tiers, warm sparkle dots, gold star topper.
   - Snowberry: broad soft pine, heavy unbroken snow bands, white berry clusters visible under the tips. Hidden by snow: inset 0.32, lift `BERRY_R * 0.7` (the Holly placement).
   - All: Small < Medium < Large steps like NobleFir; next to FrostcrownFir/HollyberrySpruce/DouglasFir Large each reads as its own species.
5. MODEL_INTEGRATION: line 55 add the 9 paths (special sizes, accents, upload pending PC-54); line 182 snow 0.22/0.28/0.50 and keys.
6. Do not run `upload`/`build`/`normalize`. Provenance line: "original, cm2 kit (`tree_common.py`), 2026-12-05, source only, upload pending (PC-54)".

## Tests (headless)
- 9 `CM2_KIT_OK` lines within 1600 / 7; `export` shows `TreeBase` and collider `Tree` each.
- Regression: `FrostcrownFir/Large`, `HollyberrySpruce/Large` built to scratchpad before/after Step 1: same `CM2_KIT_OK` counts; not committed.
- `rojo build release.project.json -o release.rbxlx`; `lune run tools/art/art.luau verify release.rbxlx` → pending = exactly the 9 new paths, 0 failed, exit 0.
- `lune run tools/check.luau` PASS, test count unchanged.

## Playtest
None now. Step 64 `SPECIALS` gains the three (15 combos) only after upload, in CM2-EVENTROBUX-ID (else 64 fails on missing art).

## Acceptance
Tests green; 9 previews meet the look rules; reviewer confirms distinct, original.

## Later: PC-54 draft (reviewer files it in "Für den Owner am PC" when green)
### PC-54 Neun Event-Baum-Modelle hochladen (CM2-EVENTROBUX-m)
- Status: offen, vor Freeze So 12:00 CET
- Art: zugriff
- Problem: 9 Event-Bäume liegen als Quelle auf `wip/CM2-EVENTROBUX`; Upload macht nur du (wie PC-42).
- Deine Schritte:
  1. PowerShell öffnen.
  2. Ausführen: `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\eventrobux wip/CM2-EVENTROBUX; cd .claude\worktrees\eventrobux; foreach ($s in "CandlelightFir","StarlightSpruce","SnowberryPine") { foreach ($z in "Small","Medium","Large") { lune run tools/art/art.luau build "Trees/$s/$z" } }`
     Zweig schon ausgecheckt: dorthin wechseln, nur die Schleife.
  3. Im Chat: „PC-54 hochgeladen“ (bei Fehler die letzte Meldung dazu).
- Prüfen: 9 `rbxm/Trees/*/*.rbxm`; jede `asset.json` mit `upload.modelAssetId`, `"version": 2`.
- Blockiert: CM2-EVENTROBUX-ID (Baum-Produkte).
- Danach: Reviewer `verify` (0 pending), committet, IDs in MODEL_INTEGRATION, pusht.
