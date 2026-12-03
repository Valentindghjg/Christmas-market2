# CM2-G9d-c — HQ 3 and HQ 4 tree species (Part M2 art lane, Part C2 config)

Written by `planner`; implemented by `modeler` (Part M2) and `implementer` (Part C2); playtest `playtester`; review/commit `reviewer` (skill `cm2-task`).
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
After HQ 3 (Alpine Hut) the player orders, prices and sells four more species, after HQ 4 (Mountain Chalet) four more, among them a columnar cypress and a weeping cedar. The Land tab's HQ 3/4 "4 new tree species" lines turn active.

## Source of truth
REFERENCE_GAME_LIVE_TEST §4.1 (HQ 3/4 names and order, OBSERVED), §4.3 (5x rule); DECISION_LOG 2026-12-03 "new tree species for every HQ before release" (R1-R5) and "art uploads run by the owner in batches"; plan `docs/plans/CM2-G9d.md` on `wip/CM2-G9d-a` (D1-D10, Amendment 1; D7 gate needs no code); Part M precedent on `wip/CM2-G9d-M` (`tree_common.py`, ArtPalette keys, deviations in PROGRESS).

## Implementer tier
Part M2: Tier MODEL (quality A: trees for sale; 24 models). Part C2: Tier S (config entries, tests, docs in the existing pattern; the purchase code and gate are unchanged).

## Skill checks
- cm2-modeling: tier A, `K.run(..., tier="A")`; per model S 800 / M 1000 / L 1200 triangles, 7 MeshParts (asset.json caps as Part M); `CM2_KIT_OK` line in the report; at most 3 render rounds per species.
- cm2-modeling: flat-shaded low-poly, Needle key plus its `Shade` core, snow on every tier, `K.seed`, `ATT_TreeBase` at (0,0,0), `COL_Tree` unrotated 1.1R x 1.1R x H; heights/radii per MODEL_INTEGRATION "Tree art (CM2-12)".
- building: original procedural geometry only; no Toolbox; no Studio-only change.
- game-design: higher HQ species cost more and earn more (5x); every value PROVISIONAL, CM2-28 reviews them.
- luau: `--!strict` kept; player text only via config display names (English-only launch).
- security: no new remote, refusal path unchanged (`SpeciesLocked` before any change).

## Rulings (PROVISIONAL; C2 records them in DECISION_LOG)
| # | Ruling |
|---|---|
| E1 | Order (`SpeciesOrder`, after ConcolorFir): SerbianSpruce, NordmannFir, KoreanFir, SpanishFir (HQ 3); GoldenSpruce, BlueIceCypress, WeepingBlueAtlasCedar, GiantNobleFir (HQ 4). |
| E2 | Wholesale S/M/L (S = round(0.75 M), L = round(1.46 M)), rarity; typical M = 5 x M: SerbianSpruce Common 45/60/88 (300); NordmannFir Uncommon 48/64/93 (320); KoreanFir Uncommon 51/68/99 (340); SpanishFir Rare 57/76/111 (380); GoldenSpruce Uncommon 66/88/128 (440); BlueIceCypress Rare 72/96/140 (480); WeepingBlueAtlasCedar Rare 78/104/152 (520); GiantNobleFir Rare 87/116/169 (580). |
| E3 | `SpeciesShortNames` adds (placement title, 13 chars max as D10): SerbianSpruce "Serb. Spruce", BlueIceCypress "Ice Cypress", WeepingBlueAtlasCedar "Atlas Cedar", GiantNobleFir "Giant Noble". |
| E4 | A level ships whole: its 4 config entries land on `main` only with its 12 models uploaded and on `main` (R5). HQ 4 never ships partial (D7 would show "coming soon" next to orderable trees). |

## Part M2 — 24 tree models (modeler)
Branch `wip/CM2-G9d-c-M`, based on `wip/CM2-G9d-M` @ `8c83a4e` (has Part M's `tree_common.py` and palette keys). If `wip/CM2-G9d-M` has reached `main` when the modeler starts, base on `main` instead. Order: HQ 3 species first, commit and push (batch 1 ready), then HQ 4 (batch 2). Do NOT run `art.luau upload` or `art.luau build` (owner uploads); use `blender ... build.py`, `art.luau export` and `render` only.

1. **`tree_common.py` generic keys** (defaults keep every existing model identical; rebuild one starter, e.g. DouglasFir Medium, and confirm the same triangle count):
   - `profile` (default 1.0): tier radius `R * (1 - taper * (i/(n-1)) ** profile)`.
   - `lean` (default 0.0): tier dict gets `"x" = lean * R * (i/(n-1)) ** 2`; needles, snow, frost, cones and the leader add `x` to their X location (`_ridge_point` too).
   - `core_h` (default 1.0): `NeedlesCore` height = `core_h * crown`, centred at `base + core_h * crown / 2`.
   - accent `"cones"`: constants `CONE_TIERS = 4`, `CONES_PER_TIER = 2`; on tiers `n-5 .. n-2`, two upright cones at point indices `k = (3*i) % p` and `k + p // 2`, each `K.cone("Cones", sp["cone_key"], 0.10, 0.05, 0.34, loc, verts=5)` with loc = `_ridge_point(tier, CONE_RADIUS * tier["R"], angle, 0.17)`, `CONE_RADIUS = 0.9` (Amendment 1).
   - Docstring: "16 sale species x 3 sizes; CM2-G9d-c adds HQ 3/4" and the new keys in the key comment.
2. **8 `SPECIES` entries** (comment `# CM2-G9d-c: HQ 3/4 species (plan docs/plans/CM2-G9d-c.md)`; all `tiers` 8/9/10 unless given, `trunk_top` None):

| Species | needle key | r | t | taper | hf | p | inner | droop | snow | leader | extra | seed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| SerbianSpruce (slender spire) | NeedleLushSerbian | 0.70 | 0.10 | 0.80 | 0.34 | 8 | 0.84 | 0.10 | 0.30 | 0.12 | accent "frost", p_size Small 7 | 1111 |
| NordmannFir (full, glossy) | NeedleLushNordmann | 1.0 | 0.10 | 0.78 | 0.34 | 10 | 0.88 | -0.02 | 0.38 | 0.10 | — | 1212 |
| KoreanFir (broad base, violet cones) | NeedleLushKorean | 0.95 | 0.08 | 0.66 | 0.30 | 8 | 0.80 | -0.05 | 0.45 | 0.08 | accent "cones", cone_key "ConeViolet" | 1313 |
| SpanishFir (stiff, blue-grey) | NeedleLushPinsapo | 0.90 | 0.12 | 0.78 | 0.36 | 11 | 0.90 | -0.08 | 0.36 | 0.10 | — | 1414 |
| GoldenSpruce (golden tips) | NeedleLushGolden | 1.0 | 0.10 | 0.80 | 0.34 | 10 | 0.86 | 0.04 | 0.30 | 0.12 | — | 1515 |
| BlueIceCypress (column) | NeedleLushIce | 0.62 | 0.04 | 0.85 | 0.42 | 8 | 0.90 | -0.04 | 0.18 | 0.04 | profile 2.6 | 1616 |
| WeepingBlueAtlasCedar (weeping, arched) | NeedleLushAtlas | 0.85 | 0.12 | 0.70 | 0.42 | 9 | 0.70 | 0.40 | 0.16 | 0.08 | tiers 6/7/8, lean 0.35, core_h 0.6 | 1717 |
| GiantNobleFir (tall trunk, teal) | NeedleLushGiantNoble | 1.05 | 0.16 | 0.66 | 0.28 | 7 | 0.72 | -0.06 | 0.46 | 0.06 | accent "frost" | 1818 |

   `core` = needle key + `Shade`. Over budget (`CM2_KIT_OVER_BUDGET`): lower `p` by 1 for that size via `p_size` (as Frasier/Concolor), comment it; still over: stop and report. Visual tuning in the 3 rounds may change snow/inner/droop/lean by at most ±0.1 each, recorded as trailing comments in Part M's form (`# plan X; G9d-c review (reason)`), never swallowing the following keys.
3. **`src/shared/ArtPalette.lua`** after the Concolor keys, comment `-- CM2-G9d-c: HQ 3/4 sale species, each with its Shade core; ConeViolet for the Korean Fir cones` (SmoothPlastic): NeedleLushSerbian {36,104,74}/{22,72,52}; NeedleLushNordmann {22,108,60}/{12,74,40}; NeedleLushKorean {44,112,80}/{28,80,58}; NeedleLushPinsapo {74,124,116}/{48,90,84}; NeedleLushGolden {176,160,66}/{108,112,48}; NeedleLushIce {138,176,206}/{92,128,160}; NeedleLushAtlas {112,156,160}/{74,112,118}; NeedleLushGiantNoble {64,128,118}/{40,94,86}; ConeViolet {96,70,140}.
4. **24 dirs** `assets/art/source/Trees/<Species>/<Size>/`: `build.py` (copy of BalsamFir's, species and docstring swapped, "(CM2-G9d-c)"), `asset.json` (displayName "<Display Name> <Size>", tier A, version 1, maxTriangles S 800 / M 1000 / L 1200, maxMeshParts 7, `upload {}`), `model.blend`; previews `assets/art/previews/Trees/<Species>/<Size>.png`.
5. **Self-review** (report): one line-up render per batch of the 4 new species next to the 8 existing (Medium): every species reads distinct in silhouette or colour; cypress reads as a column, cedar as weeping with an arched top; Atlas vs Ice vs BlueSpruce distinguishable; no tier pokes through, no snow shards; radius ≤ class R (Small 1.9, Medium 2.5, Large 3.1), lean included.
6. **Docs**: MODEL_INTEGRATION "Tree art (CM2-12)" paths: add `Trees/{SerbianSpruce,NordmannFir,KoreanFir,SpanishFir,GoldenSpruce,BlueIceCypress,WeepingBlueAtlasCedar,GiantNobleFir}/{Small,Medium,Large}` (CM2-G9d-c; new keys `profile`, `lean`, `core_h`, accent `cones`). PROGRESS entry per batch ("built, upload pending owner").
7. **Checks**: `lune run tools/check.luau` (palette keys only, test count unchanged) and the art pipeline check pass.

### Owner upload loops (dispatcher sends to the base chat when the batch is pushed; planner files them as PC entries)
Batch 1 (HQ 3, 12 models), PowerShell, one line:
`$r="C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; $w="$r\.claude\worktrees\g9dc-upload"; git -C $r fetch origin; if (Test-Path $w) { git -C $w checkout --detach origin/wip/CM2-G9d-c-M } else { git -C $r worktree add --detach $w origin/wip/CM2-G9d-c-M }; cd $w; foreach ($a in "SerbianSpruce","NordmannFir","KoreanFir","SpanishFir") { foreach ($g in "Small","Medium","Large") { lune run tools/art/art.luau build "Trees/$a/$g" } }`

Batch 2 (HQ 4, 12 models): the same line with `"GoldenSpruce","BlueIceCypress","WeepingBlueAtlasCedar","GiantNobleFir"`. Send batch 2 only after batch 1's results are committed and pushed (else the checkout fails on changed files).

After the owner writes "Bäume hochgeladen": the reviewer works in `$w`: `lune run tools/art/art.luau verify` for the batch's 12 paths, `git add assets/art`, commit `chore: upload HQ <3|4> tree models (CM2-G9d-c-M)`, `git push origin HEAD:wip/CM2-G9d-c-M`, then rebase-merge the branch to `main` (needs `wip/CM2-G9d-M` on main first).

## Part C2 — config (implementer, tier S)
Branch `wip/CM2-G9d-c` from `main` once G9d-a is on main; if G9d-a is not there yet, base on `wip/CM2-G9d-a` and rebase when it lands. Two commits: **C2a** (HQ 3 entries, E3 Serbian short name, HQ 3 tests) and **C2b** (HQ 4, its short names, HQ 4 tests). Each merges to `main` only per E4.

1. **GameConfig**: append E1 ids to `SpeciesOrder` (comment "starters, then the HQ 2, 3 and 4 species"); `Trees` entries after ConcolorFir in G9d-a's form (`requiredHqLevel` 3 or 4, `evidence = Provisional`, E2 values; display names "Serbian Spruce", "Nordmann Fir", "Korean Fir", "Spanish Fir", "Golden Spruce", "Blue Ice Cypress", "Weeping Blue Atlas Cedar", "Giant Noble Fir"), comment `-- CM2-G9d-c: names and order OBSERVED (REFERENCE_GAME_LIVE_TEST §4.1 HQ 3/4); wholesale PROVISIONAL`; E3 short names.
2. **Steps/Supplier.lua step 99**: after the HQ 2 order, `setProgression {hqLevel=3}` → pricing 12 entries (C2a); `{hqLevel=4}` → 16 (C2b); cleanup unchanged.
3. **Steps/Trees.lua step 64**: `SPECIES` adds the new ids; layout: column `c = (s-1) % 8`, block `b = (s-1) // 8`, `x = -35 + 10c`, `z = -20 + 8(size-1) + 32b` (specials stay at z 4); header counts 38 (C2a) / 50 (C2b) trees.
4. **Docs**: GAME_DESIGN HQ bullet: HQ 3/4 species live (names, typical M prices); DECISION_LOG entry "CM2-G9d-c" with E1-E4 (one line each).

Existing tests to adjust (no count change): GameConfig_Test species-order list and tree count (12/16), A2 evidence loop over levels 2..max, A3 `expected` extended by 300,320,340,380 (C2a) and 440,480,520,580 (C2b); SupplierCatalog_Test `#list` 36/48; TreeArt_Test `5 * 36` / `5 * 48`; Progression_Test HQ 3 active true (C2a), HQ 4 true (C2b). Any other failure: stop and report.

| Test file | New test (C2a: HQ 3; C2b: the same for HQ 4) | Asserts |
|---|---|---|
| GameConfig_Test | HQ 3 species follow the 5x rule | requiredHqLevel 3, E2 wholesale/rarity, typicalMediumFor = 5 x M, E3 short names, `speciesAtHqLevel(3)` = 4 in E1 order |
| BusinessState_Test | HQ 3 species gated | hqLevel 2: placeCart SerbianSpruce Medium 1 → `SpeciesLocked`, cash/stock/revision unchanged; hqLevel 3: ok, cash −60 (HQ 4: GoldenSpruce, −88) |
| PricingService_Test | summary at HQ 3 | 12 entries, entry 9 SerbianSpruce typicalMedium 300 (HQ 4: 16, entry 16 GiantNobleFir 580) |
| CustomerProfile_Test | HQ 3 widens the cycle | `create(9,3)` SerbianSpruce, `create(12,3)` SpanishFir, `create(n,2)` unchanged for n 1..8 (HQ 4: `create(13,4)` GoldenSpruce, `create(16,4)` GiantNobleFir) |

Expected: baseline + 4 per commit (on G9d-a's 1383: 1387, then 1391).

## Playtest (Studio, via playtester; purchase path, leads its batch)
Needs the level's models on main. Steps 99 and 64 as changed above. Manual: Supplier shows 12 cards at HQ 3 and 16 at HQ 4 without gaps, long names (Weeping Blue Atlas Cedar) not clipped on supplier and pricing cards (clipped: FAIL, planner amends); Land tab HQ 3/4 "4 new tree species" without "(coming soon)"; a placed BlueIceCypress and WeepingBlueAtlasCedar show art and the short title.

## Acceptance
- `lune run tools/check.luau`: `CHECK PASS ... tests=<base+4>/<base+4> ...` per C2 commit; ui_scan 0; art pipeline check pass for M2.
- Models: 24 with sources, previews and budgets met; self-review passed; uploads by the owner only.
- Gating as G9d-a for the new species; refused orders change nothing; schema stays 29; Studio 99 and 64 PASS.

## Freeze fit (Sun 2026-12-06 ~12:00 CET)
Minimum: HQ 3 (batch 1 + C2a). Batch 1 pushed by Fri 2026-12-04 18:00 CET; batch 2 by Sat 2026-12-05 18:00 CET; C2b merged and step 99/64 rerun by Sun 10:00 CET, else HQ 4 ships after the ad (sources stay on main without config, harmless). New shapes are HQ 4 only, so they cannot delay the minimum.

## Out of scope
Species icons (D9 fallback), checkout stations (G9d-b), balance retune (CM2-28), Frostcrown Small (CM2-FIRSMALL), teaser cards for locked species.

## Amendment 1 (2026-12-03, batch 1 review)
- **Accepted:** `CONE_RADIUS = 0.9` (constant in `tree_common.py`, with its comment), not 0.6. Reason: at 0.6 the next tier covered the cones and only violet slivers showed (render round 2). This is a fixed plan value, not a ±0.1 tuning. Cones stay KoreanFir only; batch 2 has no `cones` users, so nothing else changes.
- **Accepted:** batch 1 did not add `profile`, `lean`, `core_h`. Batch 2 adds them exactly as Part M2 item 2 says (defaults 1.0 / 0.0 / 1.0), so all 12 HQ 3 models stay unchanged. The cone `loc` gets the `lean` X offset like the other accents. After the change, re-export and re-render one HQ 3 species (Medium) and one Part M species: the geometry must be the same as before, or the modeler stops and reports.

## Amendment 2 (2026-12-03, batch 2 review)
Round 4 is allowed for batch 2 only (one more render round). Still failing after it: stop and report; do not tune further.
- **Accepted as tunings:** GoldenSpruce as built; cypress snow 0.28 (+0.10, at the limit); cedar droop 0.30, inner 0.80.
- **BlueIceCypress (FAIL 1):** `hf` 0.24, `profile` 3.0 (the scratch values; fixed plan values, not ±0.1 tunings). Comment: `# plan hf 0.42 / profile 2.6; G9d-c review (read as a bullet with a bare spire)`. Rest unchanged.
- **WeepingBlueAtlasCedar (FAIL 2):** `lean` is used by the cedar only, so its formula may change; every other model must stay identical.
  - `tree_common.py`: `x` becomes cubic and clamped. New constant `LEAN_STEP = 0.8  # a tier's lean-side rim never passes the tier below (CM2-G9d-c)`. In the tier loop: `x = lean * R * (i/(n-1)) ** 3`; for `i > 0`, `x = min(x, prev_x + LEAN_STEP * (prev_R - R_i))`. Update the `lean` key comment ("cubic, clamped by LEAN_STEP").
  - New key `nod` (default 0.0, degrees): leader is tilted toward +X: `K.cone("Leader", ..., loc, rot=(0, nod, 0))` with `loc = (x_top + sin(a) * leader_h / 2, 0, tip - leader_h + cos(a) * leader_h / 2)`, `a = math.radians(nod)`. With `nod` 0 this equals today's `loc`.
  - New key `snow_on` (default True): False skips the Snow loop for that species.
  - Cedar values: `lean` 0.35, `nod` 35, `leader` 0.14 (plan 0.08; carries the arch), `snow_on` False (snow on hanging points always shards; the cedar reads by colour and silhouette). Comments in Part M's form.
  - Self-review check for the cedar changes to: the leader visibly arches over toward +X; no tier rim steps out past the tier below on either side; no snow parts.
- **GiantNobleFir (FAIL 3):** `r` 0.95 (Medium 2.375, Large 2.945, Small 1.805). Rule: new species must stay within class R. EasternWhitePine (1.05) stays as built (accepted under CM2-G9d, models not rebuilt); record it in the PROGRESS entry as a known deviation.
- **Identity check (as Amendment 1):** after the `tree_common.py` change rebuild DouglasFir Medium and KoreanFir Medium; geometry and triangle counts must be the same as before, else stop and report.
- **Docs:** add `nod` and `snow_on` to the MODEL_INTEGRATION key list in Part M2 item 6.

## Amendment 3 (2026-12-03, C2b Studio FAIL)
Evidence: Studio step 64 FAIL `Trees/WeepingBlueAtlasCedar/Small has fewer than 5 MeshParts`. The cedar has Trunk, RootFlare, NeedlesCore, Needles (4) because Amendment 2 set `snow_on` False; the other HQ 4 species have 5-6. Supplier at HQ 4 (16 cards, cedar label fits) PASS.

**Decision: adjust the test rule, no model change, no new upload.** The 4 meshes are the cedar's full authored set (Amendment 2 removed Snow on purpose); a 5th mesh would mean rebuild, re-export and an owner upload before the freeze for no visual gain. The rule stays 5 for every other species, so a lost Snow mesh elsewhere still fails.

Implementer tier: **S** (one playtest step file, test-only; no runtime code, config or art).

1. `tests/studio/Playtest/Steps/Trees.lua` (step 64), next to `TOLERANCE`:
   ```lua
   -- MeshParts per display tree: Trunk, RootFlare, NeedlesCore, Needles, Snow (+ accents).
   local MIN_MESH_PARTS = 5
   -- The cedar has no Snow mesh (snow_on false, plan CM2-G9d-c Amendment 2).
   local MIN_MESH_PARTS_BY_SPECIES: { [string]: number } = { WeepingBlueAtlasCedar = 4 }
   ```
   `artMode` gets a 4th parameter `speciesId: string`; the check becomes `local minimum = MIN_MESH_PARTS_BY_SPECIES[speciesId] or MIN_MESH_PARTS` and `check(#meshParts(model) >= minimum, string.format("%s has %d MeshParts, expected at least %d", label, #meshParts(model), minimum))`. `artTree` passes `speciesId` through; the `artTree`/`artMode` calls on combos pass `combo.speciesId`; the roof-tree call passes the car's local `speciesId`. No other change in step 64.
2. `tests/studio/Playtest/Steps/Supplier.lua` step 99: the HQ 3/4 asserts (3b, 3c) already run and check 12 and 16; only the detail string is stale. New return string: `"BalsamFir refused at HQ 1 (4 pricing entries), 12 at HQ 3, 16 at HQ 4, ordered at HQ 2 for $90 (8 entries), landed M2, placed as art"`.
3. **Acceptance wording** (Playtest section, manual item): replace "Land tab HQ 3/4 \"4 new tree species\" without \"(coming soon)\"" with "Land tab at HQ 2 and HQ 3 lists the next upgrade's \"4 new tree species\" without \"(coming soon)\"; at HQ 4 it shows \"Fully upgraded\"". The HQ 3 observation from this run satisfies the HQ 4 part.
4. PROGRESS entry (with the C2b record): Amendment 3 rule change and its reason, one line.

Checks: `lune run tools/check.luau` CHECK PASS, test count unchanged (no new unit tests); ui_scan 0. One commit `test(playtest): per-species mesh minimum for the cedar (CM2-G9d-c)`.

**Studio re-check** (playtester, full mode, synced main with this commit): steps 64 and 99 only (plus smoke). Pass: `[PLAYTEST] PASS 64 TREE_ART` with header 50 trees and no MeshPart failure for any of the 16 species x 3 sizes; `[PLAYTEST] PASS 99 HQ_SPECIES` detail naming "12 at HQ 3, 16 at HQ 4". Any other failure: stop and report.
