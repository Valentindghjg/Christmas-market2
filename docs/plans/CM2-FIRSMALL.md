# CM2-FIRSMALL — the `Trees/FrostcrownFir/Small` console line

Planner: `planner`; implementer: `implementer` (tier S); pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
The console line `[ART] MissingArtAsset Trees/FrostcrownFir/Small` goes away. No model is built: the line comes from a deliberate fallback probe in a playtest, not from gameplay.

## Findings (why the backlog ticket's MODEL scope is replaced)
| Fact | Evidence |
|---|---|
| The only code that asks for `Trees/FrostcrownFir/Small` is playtest step 64 (e). It requests the path **on purpose** to test the primitive fallback, and it asserts `TreeArtMode == "Primitive"` and `TreeArtPath == "Trees/FrostcrownFir/Small"`. | `tests/studio/Playtest/Steps/Trees.lua` lines 350-360 |
| Step 64 (TREE_ART) runs only in full mode or as `only = {"64"}`. It is not in `RunPlaytest.SMOKE`, so the line appears in full or step-64 runs, not in "every Studio run". | `tests/studio/Playtest/RunPlaytest.lua:22`; Trees.lua line 2 |
| No game path requests a special in Small: FrostcrownFir and HollyberrySpruce are not in the GameConfig species list, the shop products `TreeFrostcrown`/`TreeHollyberry` grant nothing ("coming soon"), and the shop preview uses `/Large`. | `src/shared/ShopConfig.lua:78-79`, `src/shared/ShopView.lua:61` |
| Already documented as an expected warning (ASSETWARN rule). | `docs/MODEL_INTEGRATION.md` line 55 |
| A Small model alone would **fail** step 64 (e): the probe would get art, not the primitive. Step 64 must change in either option. | Trees.lua line 357 |

Decision (planner, technical): option A below. Option B is recorded only for the case where specials go on sale in a later update.

## Source of truth
DECISION_LOG 2026-12-03 "art uploads run by the owner in batches"; ASSETWARN (`docs/archive/DECISION_LOG_2026-11-26.md`); "new tree species for every HQ" R5.

## Implementer tier
Tier: S. Reason: a playtest-only change plus one doc line; no game code, no save, money, inventory or remote change, no model and no upload.

## Skill checks
- collaboration-mode: reversible test-only change; the planner decided it, so the implementer does not ask.
- tooling: Rojo and the repository are the source of truth; `lune run tools/check.luau` must pass; print only failures and the summary.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `tests/studio/Playtest/Steps/Trees.lua` | Change | Step 64 (e) probes a reserved species name that never has art |
| `docs/MODEL_INTEGRATION.md` | Change | The expected-warning sentence names the new probe path |

## Data and config
Probe species: `FallbackProbe` (matches `^%u%w*$` in `TreeArt.path`, so the path is not rewritten to DouglasFir). Probe path: `Trees/FallbackProbe/Small`. Name reserved: no art may ever be created under `Trees/FallbackProbe/`.

## Steps
1. In `Trees.lua`, step 64 block (e) (lines 350-360):
   - Add a local next to `SPECIALS` (line 38): `local FALLBACK_PROBE = "FallbackProbe" -- reserved species name; never has art`.
   - Change `WorldService.attachNpcTree(dummy, "Small", "FrostcrownFir")` to `WorldService.attachNpcTree(dummy, "Small", FALLBACK_PROBE)`.
   - Change the path check to `== "Trees/FallbackProbe/Small"`. Leave the message format unchanged.
   - Replace the comment with: `-- (e) a species without art falls back to the primitive. "FallbackProbe" is a reserved name that never has art, so WorldService.reportMissing logs the expected warning "[ART] MissingArtAsset Trees/FallbackProbe/Small" once during this step.`
2. In `docs/MODEL_INTEGRATION.md` line 55, replace the last two sentences with: `Expected playtest warning (ASSETWARN rule, not a missing asset): playtest step 64 (e) asks for the reserved path `Trees/FallbackProbe/Small` on purpose to check the primitive fallback, so `[ART] MissingArtAsset Trees/FallbackProbe/Small` appears once during that step (full mode or `only = {"64"}`), never in a smoke run. No game path requests it; never create art under `Trees/FallbackProbe/`. The specials FrostcrownFir and HollyberrySpruce have only Large models (shop preview); Small and Medium come with the update that sells them (CM2-FIRSMALL option B).`
3. Change nothing else. `grep -rn "FrostcrownFir/Small" src tests docs/MODEL_INTEGRATION.md` must return no matches afterwards.

## Tests (headless)
None new: step 64 runs only in Studio. `lune run tools/check.luau` must PASS with the same passed/run count as before the change (the implementer records both numbers).

## Playtest (Studio, via playtester)
Batched into "Studio-Test ausstehend" (playtest-only change, no saves, money or world wiring).
1. `runPlaytest { mode = "full", only = { "64" } }` → step 64 PASS; the summary line includes "fallback primitive ok".
2. Console during the run: exactly one `[ART] MissingArtAsset Trees/FallbackProbe/Small`; no `Trees/FrostcrownFir/Small` line.

## Acceptance
- `lune run tools/check.luau` PASS, test count unchanged.
- The grep in step 3 returns no matches.
- Studio (batched): playtest steps 1-2 above.

## Option B (not chosen): build the special Small models
Tier MODEL (modeler, quality tier A, because these are trees for sale). Use it only when the specials go on sale. Scope: Small and Medium for **both** specials, which is 4 models (`Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium}`), because R5 requires all three sizes and one Small model alone does not make a species shippable. Sources via `T.build` in `tree_common.py`, like `FrostcrownFir/Large`. The modeler works in a separate git worktree that Rojo does not serve, so nothing syncs into Studio mid-run. `lune run tools/art/art.luau verify` must be green. It needs an **owner upload batch** (`art.luau build`/`upload`, owner only, DECISION_LOG 2026-12-03 R1/R2) filed as a PC entry. It needs option A first, or step 64 (e) fails. It does not fit the freeze on Sun 2026-12-06 12:00 CET, so it ships after the ad.

## Out of scope
New models; WorldService, TreeArt or reportMissing changes (the warning stays, with a self-explaining path); the backlog entry (the reviewer ticks it and updates `docs/BACKLOG_INDEX.md`).
