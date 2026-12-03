# CM2-HUDTILE10 — Left HUD tiles 10 % larger

Written by: `planner` (Opus 5.5) after the first implementation attempt stopped (3 headless failures, reverted).
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The left tile column (Shop, Quests, Game Pass, Advent, Event) looks the same but bigger: ×1.1 on desktop and tablet, the largest size that still fits the CM2-UIHALF phone cap on phones (about ×1.05 per side, so about 10 % more tile area).

## Source of truth
- Owner 2026-12-03 ~19:20 (DECISION_LOG "2026-12-03 — owner: Advent reveal, …"; backlog entry CM2-HUDTILE10): „nicht verändert, aber … so 10% größer“.
- DECISION_LOG "2026-12-02 — CM2-UIHALF planner ruling R1": on phones each HUD box is at most 55 % of its old area and 85 % of each old dimension; desktop and tablet at most 55 % per dimension. Hit areas 44x44 px, 12 px text floor, 20 % phone limit.

**Planner ruling (MINOR, no owner input needed):** the UIHALF phone cap stays. Desktop ×1.1 fits inside the desktop cap (column 147x233 ≤ 148.5x235.4). On phones ×1.1 gives 100x133 = 13300 px² > cap 11781; the largest uniform-looking size that fits is column 95x124 = 11780 px² (tiles 46x36, about +5 % per side). Reasons: the owner said "a bit", phone space is tight, and the cap is an owner-approved size rule. The reviewer adds this ruling as one line to DECISION_LOG.

## Implementer tier
Tier: S. Reason: config values in `UiTheme.HudTiles` plus test expectations; no logic, save, money or remote change.

## Skill checks
- roblox-gui: phone first; every tile tap area stays ≥ 44x44 and inside the safe area; nothing in the thumbstick reserve (96 px).
- roblox-gui: place by layout boxes from `UiTheme`, no hard-coded px in `UiKit`.
- collaboration: done means verified (headless PASS plus the Studio desktop reading below).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `UiTheme.HudTiles.regular` and `.compact` values (block at the "CM2-UIREF-HUD" comment); add one comment line `-- CM2-HUDTILE10: tiles ×1.1 on desktop; phones +5 % per side (UIHALF area cap).` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | update "HUD follows #s3" and "phone HUD follows #p3"; add one test |

## Data and config
`UiTheme.HudTiles.regular` (×1.1, OWNER DECIDED): `tile` 64x72 → 70x79, `wide` 134x52 → 147x57, `gap` 6 → 7, `rowGap` 8 → 9, `badge` 40 → 44, `wideBadge` 36 → 40, `badgeTop` 6 → 7, `widePad` 8 → 9, `text` 13 → 14, `wideText` 15 → 17.

`UiTheme.HudTiles.compact` (PROVISIONAL, planner ruling above): `tile` 44x34 → 46x36, `wide` 92x32 → 95x34, `gap` 4 → 3, `rowGap` 11 → 9, `badge` 16 → 17, `wideBadge` 20 → 21.

Unchanged: `left` (24 / 10), compact `badgeTop` 2, `widePad` 4, `text` 12, `wideText` 12, every `action*`, `key*` value, and all of `HudPills`.

Why these phone values: `rowGap` 9 = the hit-box overhang of a 36 px tile (4) plus a 34 px wide tile (5), so tap areas touch but do not overlap (`UiTheme.overlaps` is strict); `gap` 3 keeps `wide.w = 2 * tile.w + gap` at 95 so the column is 95 wide; 95 x (36 + 9 + 34 + 9 + 36) = 11780 ≤ 11781.

## Steps
1. Set the values above in `UiTheme.lua`. No other source change.
2. In "HUD follows #s3" (1920x1080) replace the four tile-column lines with:
   `expectBox(columns.column, 24, 467, 147, 145)`, `expectBox(columns.tiles[1], 0, 0, 70, 79)`, `expectBox(columns.tiles[2], 77, 0, 70, 79)`, `expectBox(columns.tiles[3], 0, 88, 147, 57)`. Pill and action lines unchanged.
3. In "phone HUD follows #p3" (844x390) replace `expectBox(columns.column, 10, 134, 92, 122)` with `expectBox(columns.column, 10, 133, 95, 124)`. Other lines unchanged.
4. Add test `HUD tiles 10 % larger (CM2-HUDTILE10)` right after "HUD at half size":
   - for `regular` and `compact`: `wide.w == 2 * tile.w + gap`;
   - `regular.tile` is 70x79 and `regular.wide` 147x57;
   - at 666x374 and 844x390: `tileColumnLayout(m, HALF_SHAPES).column` bottom (`y + h`) ≤ `actionTileLayout(m, 1)[1].y - 8`.
5. Do not change "HUD at half size" or any cap. If any other existing test fails, stop and report.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | HUD follows #s3 | new column/tile boxes (step 2) |
| UiTheme_Test | phone HUD follows #p3 | column 10, 133, 95, 124 |
| UiTheme_Test | HUD tiles 10 % larger (CM2-HUDTILE10) | step 4 |
| UiTheme_Test | HUD at half size, HUD hit areas never overlap, phone HUD stays under 20 %, HUD text floor, tile snow cap, centring tests | unchanged, must pass |

## Playtest (Studio, via playtester)
Desktop only; phone sizes go to the CM2-RC10 phone check (live check (8)).
1. Play, viewport about 1564x730, player on the square, HUD visible.
2. Read the Shop tile `AbsoluteSize` → 70x79 (±1); the Event/wide tile 147x57 (±1).
3. The column is vertically centred on the viewport: |`Rail.AbsolutePosition.Y` + rise + `Rail.AbsoluteSize.Y`/2 − viewport height/2| ≤ 8, where rise = `GuiService.TopbarInset.Max.Y` (58 on desktop; `AbsolutePosition` is in gui space, below the top bar). In gui space alone the centre is (gui height − rise)/2. No overlap with the Layout/Decorate action tiles or the pills.
4. `probe ""` → 0 problems.

## Acceptance
- Checks: `lune run tools/check.luau` PASS; test count = the count before this task + 1 (one new test).
- Desktop tiles ×1.1 as listed; phone column 95x124 at 844x390, within the UIHALF area cap; all hit areas ≥ 44 and non-overlapping.
- Studio desktop reading as above.

## Out of scope
Pills, action tiles, key caps, the phone cap itself, tablet-specific values, icon art.

## Amendment 2026-12-03 (Studio reading, step 3)
- Reading at 1564x730: `Rail` frame top 184, bottom 429 (gui space), centre 306.5. Marked FAIL against 365; that compared gui space with screen space.
- Code check: `tileColumnLayout` sets top = floor((H − rise − h)/2) in gui space; with gui H 672 (730 − 58), rise 58 and column h 233 (79+9+79+9+57), top = 190 and the frame (RailInset 6) is 184..429. Exactly what was read. Screen centre = 306.5 + 58 = 364.5, |364.5 − 365| ≤ 8: **PASS**.
- Not a regression: HUDTILE10 changed only tile sizes; the centre (H − rise)/2 does not depend on them. Before HUDTILE10 it was the same (±1 from floor).
- Step 3 rewritten above. The CM2-UIFIX1 R3 queue rule (`Rail.Y + 58 + Rail.H/2` within 8 of 365) was already correct and is met by this reading. No code change.
