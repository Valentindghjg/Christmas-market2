# CM2-TREEICONS — Supplier tree pictures for all 21 species

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Every species shows its own picture wherever `MarketGoods.icon` is used (Supplier, Pricing, stocking header): the 5 Robux trees at once (uploaded product pictures), the 12 others after Batch 24/25 is cut and uploaded (tree glyph until then).

## Source of truth
Owner live 2026-12-06 („wieso ist manchen bäumen noch kein foto“); base-chat decisions 1-3; feature freeze look fix, no schema. Pattern: Batch 23 in `docs/art/OWNER_UI_PROMPTS.md`.

## Implementer tier
Tier: S. Reason: UI config map, tool rows, tests and docs in existing patterns; no save, money or remote change.

## Skill checks
- gui: a piece not ready falls back to the `tree` glyph (no empty slot, no layout change).
- luau-core: tests must not depend on `pairs` order.
- tooling: raw sheets stay untracked owner files; checks gate on counts.
- localization: no new player text.

## Branches and files
`wip/CM2-TREEICONS` (own worktree from `main`): `src/shared/UiTheme.lua`, `tools/ui/cut_raw.py`, `tests/studio/Cases/UiTheme_Test.lua`, `tests/tools/ui_assets.luau`.
`main` (main checkout, own commit `docs: Batch 24/25 supplier tree prompts (CM2-TREEICONS)`): `docs/art/OWNER_UI_PROMPTS.md`. Already on `main` by the planner: this plan, backlog 54l + PC-59, index row 0a.

## Data and config
All new icon names get `IconFallback = "tree"` and a `PendingArt` value:
- Robux (uploaded, show at once): FrostcrownFir `treefrostcrown` → `art_product_TreeFrostcrown`; HollyberrySpruce `treehollyberry` → `art_product_TreeHollyberry`; CandlelightFir `treecandlelight` → `art_product_EventTreeCandlelight`; StarlightSpruce `treestarlight` → `art_product_EventTreeStarlight`; SnowberryPine `treesnowberry` → `art_product_EventTreeSnowberry`.
- Pending (icon `tree<n>` → `art_tree_<n>`): BalsamFir balsam, NorwaySpruce norway, EasternWhitePine whitepine, ConcolorFir concolor, SerbianSpruce serbian, NordmannFir nordmann, KoreanFir korean, SpanishFir spanish, GoldenSpruce golden, BlueIceCypress cypress, WeepingBlueAtlasCedar cedar, GiantNobleFir giantnoble.

Verified: the 5 `art_product_*` keys are in `UiAssets.Pieces` with real ids (128×128, tint false). They go in **PendingArt, not ArtIcons**: `UiAssets_Test` "art pieces" requires ArtIcons pieces to be 64×64 (count 59 stays). `iconBadge` scales them to the badge.

## Steps
1. `UiTheme.lua` `SpeciesIcons` (≈ line 953): the 5 Robux ids → their new icon names (no more `"treespruce"`), plus 12 rows in `SpeciesOrder` order; base 4 unchanged. Right after the table one block `-- CM2-TREEICONS:` with 17 `UiTheme.PendingArt.<icon> = "<key>"` and 17 `UiTheme.IconFallback.<icon> = "tree"` lines (style as the CM2-HOTFIX1-B VIP block).
2. `cut_raw.py`, after the Batch 23 row, comment `# Batch 24/25, supplier tree icons (CM2-TREEICONS); optional: skipped while the raw file is missing.`, two rows: `{"file": "icon_sheet_24.png", "cols": 3, "rows": 2, "low": 128, "high": 235, "min_part": 100, "optional": True, "names": ["tree_balsam", "tree_norway", "tree_whitepine", "tree_concolor", "tree_serbian", "tree_nordmann"]}`; same for `icon_sheet_25.png` with `["tree_korean", "tree_spanish", "tree_golden", "tree_cypress", "tree_cedar", "tree_giantnoble"]`. No LAYOUTS (icon mode = 64×64, tint false). Do not run `cut_raw.py`.
3. `Pipeline.luau` ART_NAMES: **not now** (as Batch 23): `requiredNames` feeds the headless test "the committed manifest passes check", which fails for uncut names. At the cut: +12 under `-- CM2-TREEICONS Batches 24 and 25`, count test 167 → 179.
4. `OWNER_UI_PROMPTS.md` (`main`): append `## Batch 24/25: supplier tree icons (owner live 2026-12-06, base chat; task CM2-TREEICONS)` in the Batch 23 format: German "Kurz für dich" (files `icon_sheet_24.png` / `icon_sheet_25.png` in `assets\ui\raw\`; check no text, six trees in order with space; glyph until then); per sheet a table (#, File, What it shows, Used where = species display name) and "Prompt (copy as one block, verbatim):" copied verbatim from PC-59 in `docs/CLAUDE_BACKLOG.md`; "For the agents (English)": keys `art_tree_<n>` 64×64 tint false, PendingArt wired, cut rows ready, ART_NAMES +12 at cut, upload owner-only.
5. `lune run tools/check.luau`; commit on the wip branch: `ui: species icons for all 21 trees, Batch 24/25 cut rows (CM2-TREEICONS)`.
6. Follow-up (after PC-59 phase A): cut, ART_NAMES +12, `ui_assets check` 179 ok, PC-59 phase B upload, `generate`, merge with the next publish.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| `UiTheme_Test.lua` | `CM2-TREEICONS every species has a picture` | per id in `GameConfig.SpeciesOrder`: `SpeciesIcons[id]` set, `ArtIcons[icon] or PendingArt[icon]` set, `IconFallback[icon] == "tree"`; only BlueSpruce → `treespruce`; 21 icon names distinct; the 17 PendingArt values exactly as above; the 5 `art_product_*` in `UiAssets.Pieces` with `id ~= 0`; `MarketGoods.icon("BalsamFir") == "treebalsam"`, `MarketGoods.icon("FrostcrownFir") == "treefrostcrown"` |
| `tests/tools/ui_assets.luau` | `batch 24/25 cut rows are ready` | `cut_raw.py` text contains both sheet names, the 12 `"tree_<n>"` names and `"optional": True`; no `art_tree_<n>` of the 12 in `Pipeline.requiredNames()` (count 167) |

Existing "batch 2 icon maps", "art pieces" (59) and the MarketGoods icon test stay green unchanged.

## Playtest (Studio, via playtester)
None today (owner). Queue: Lot Manager > Supplier, a Robux tree shows its product picture; one of the 12 shows the tree glyph.

## Acceptance
- `lune run tools/check.luau` green; headless count = `main` baseline + 2.
- No PNG, manifest or `UiAssets.lua` change; `ui_assets check` 167 ok.
- OWNER_UI_PROMPTS Batch 24/25 on `main` with both prompts verbatim.

## Out of scope
Cut, upload, `generate` (follow-up); new art for the 4 base species; publish.

## Amendment 1 (planner 2026-12-06, implementer stop at step 1)
- Add to the wip files: `tests/studio/Cases/LotStatsView_Test.lua`, line 436 ("catalog shows unlocked specials"): `"treespruce"` → `"treehollyberry"` (the cell icon comes from `MarketGoods.icon` → `SpeciesIcons`).
- Grep of `tests/` for `treespruce`: no other expectation is tied to `SpeciesIcons` (LotStatsView_Test:77 `treedouglas` is unchanged). `ShopView_Test.lua:97` tests the separate `ShopView` map (`ShopView.lua:68-72`); both stay as they are.
