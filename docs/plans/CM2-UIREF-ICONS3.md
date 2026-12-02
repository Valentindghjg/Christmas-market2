# CM2-UIREF-ICONS3 — Illustrated icons, batch 3 (`icon_sheet_3.png`)

Planner `planner`; implementer `implementer-high`; pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
Employees hire cards, the Pricing tab sentiment and the Advent doors show the owner's art; the nine later-feature icons are cut and uploaded only.

## Source of truth
Backlog entry (a)–(c); plans `CM2-UIREF-ICONS.md`, `-ICONSb.md`, `-ICONS2.md`; `docs/UI_ICON_BRIEF.md` "Batch 3" and "Later".
**Measured 2026-12-02** (1774×887 RGBA): alpha 0 background (556k px) with a 1–127 halo (166k), icon bodies 250–254 (776k), only 1538 px at 255. `low` 128 / `high` 235 (as batch 1) gives one main component per cell (≥ 32k px) and joins the cocoa steam. Detached parts (largest cell only would drop them): moon stars 4023/1268/927 px (`icon_track_dreamy`), gift sparkles 400/360/206/200 (`advent_special`), one storm snowflake 212; no other part ≥ 50 px in any cell → new opt-in `min_part` 150.

## Implementer tier
Tier: M. Reason: cutter option, 18 pieces, a new `UiKit` helper and wiring in three modules; client and tooling only.

## Skill checks
- gui: art never changes a control's size or position; images Active/Interactable false; every element pair that shows together checked (door art vs door text, phone and desktop); `probe ""` 0 problems.
- gui: fallback = tinted icon or text as today; re-applied via `UiSkins.onReady`; UI shows server state only (sentiment from the server entry).
- localization: no new or changed player text.
- luau-core: `if` expressions, no `and/or` with falsy values, no `pairs` order.
- tooling: cut deterministic (second run changes no file; the 48 earlier PNGs byte-identical); `UiAssets.lua` only via `generate`.
- collaboration: existing upload key; nothing published, no paid product; done = verified with evidence.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `tools/ui/cut_raw.py` | Change | `min_part` option, one `SOURCES` row |
| `assets/ui/png/art/*.png` | New (18) | derived icons |
| `manifest.json`, `uploads.json`, `src/shared/UiAssets.lua` | Change | entries, IDs (tools only) |
| `tools/ui/lib/Pipeline.luau` | Change | 18 names in `ART_NAMES` |
| `src/shared/UiTheme.lua` | Change | maps below |
| `src/client/UiKit.lua` | Change | `setCornerArt` |
| `src/client/LotManagerTabs/EmployeesTab.lua`, `PricingTab.lua`, `src/client/AdventPanel.lua` | Change | wiring |
| `assets/ui/README.md` | Change | provenance |
| tests below | Change | tests |

Commit exactly these; never `assets/ui/raw/`, `assets/store/` or `.gitignore`.

## Data and config
`SOURCES` row appended after `icon_sheet_2.png`: `file` `icon_sheet_3.png`, `cols` 6, `rows` 3, `low` 128, `high` 235, `min_part` 150, names: `icon_storm, icon_netting, icon_cocoa, icon_radio, icon_track_jolly, icon_track_calm, icon_track_dreamy, icon_track_merry, icon_decor_shop, staff_cashier, staff_worker, staff_manager, mood_bargain, mood_fair, mood_pricey, mood_toohigh, advent_door, advent_special`. Icon mode (no `LAYOUTS`).

`UiTheme` additions (— = no tinted fallback: text as today):

| Icon name | `ArtIcons` | `IconFallback` |
|---|---|---|
| staffcashier / staffworker / staffmanager | art_staff_cashier / _worker / _manager | employees |
| moodbargain / moodfair / moodpricey / moodtoohigh | art_mood_bargain / _fair / _pricey / _toohigh | — |
| adventdoor / adventspecial | art_advent_door / art_advent_special | — (corner art reads `ArtIcons` only) |

- `UiTheme.StaffIcons = { Cashier = "staffcashier", LotWorker = "staffworker", LotManager = "staffmanager" }`
- `UiTheme.SentimentIcons = { Bargain = "moodbargain", Fair = "moodfair", Pricey = "moodpricey", TooHigh = "moodtoohigh" }`
- `UiTheme.AdventIcons = { door = "adventdoor", special = "adventspecial" }`
- `UiTheme.Icon` += `corner = 16`, `cornerInset = 2` (PROVISIONAL).
- The nine later icons get no `ArtIcons` entry (STORM, NET1, COCOA1, RADIO1, DECO1 map them).

## Steps
0. `lune run tools/ui/ui_assets.luau status` → `102 ok`, else stop and report.
1. `cut_raw.py` `cut_source`: after `best` is built, `keep = {label}` for the cell; when `source.get("min_part")` is set, add every label whose centroid cell equals that cell and whose size ≥ `min_part`. The piece copies pixels whose label is in `keep`; the edge test uses `labels[q] not in keep` for the four neighbours. Without `min_part` the output is byte-identical to today. Add the row. Two runs → `[CUT] wrote 66 pieces`, the second changes no file; `git status` shows only the 18 new PNGs and the manifest.
2. `Pipeline.luau` `ART_NAMES` += the 18 `art_*` names in sheet order (120). `check`, `upload` (18 new), `status` (120 ok; rerun `upload` for pending), `generate`.
3. `UiTheme.lua`: the additions above (`ArtIcons` and `IconFallback` under a `-- CM2-UIREF-ICONS3` comment).
4. `UiKit.lua`: `function UiKit.setCornerArt(target: GuiObject, name: string)`, pattern of `setArtImage`: attribute `CornerArtName`; weak `cornerBound` table, bound once to `UiSkins.onReady` (skip when `target.Parent == nil`). Apply: `art = UiTheme.ArtIcons[name]`, `content = if art ~= nil then UiSkins.content(art) else nil`; nil → destroy child `CornerArt`; else reuse/create ImageLabel `CornerArt`: BackgroundTransparency 1, BorderSizePixel 0, ScaleType Fit, Size `fromOffset(iconTheme.corner, iconTheme.corner)`, Position `fromOffset(iconTheme.cornerInset, iconTheme.cornerInset)`, AnchorPoint (0, 0), ZIndex `zLayer.icon`, Active/Interactable false, ImageColor3 white, Image = content. Never touches text, padding or size.
5. Call sites:
   - `EmployeesTab.lua`, card build after the `Name` label: `UiKit.setIcon(name, UiTheme.StaffIcons[role], "left")`.
   - `PricingTab.lua` render, after `card.sentiment.Text = view.sentiment`: `UiKit.setIcon(card.sentiment, UiTheme.SentimentIcons[entry.sentiment], "left", true)` (non-nil whenever `view` is non-nil).
   - `AdventPanel.lua` door loop, after the outline block: `UiKit.setCornerArt(button, if SPECIAL_DOORS[door] then UiTheme.AdventIcons.special else UiTheme.AdventIcons.door)`.
6. `assets/ui/README.md` "Illustrated icons": `icon_sheet_3.png` (owner, ChatGPT image, provenance as batch 1), its `sha256sum`, thresholds 128/235 and `min_part` 150 with the measurements above, the nine later icons unwired.

Expected fallback look per element (until art is ready):
| Element | Art ready | Fallback |
|---|---|---|
| Staff card `Name` | 20 px staff art left of the name | tinted `employees` icon left of the name; neither ready → text only, no padding |
| Pricing `Sentiment` | 16 px mood face left of the sentence | sentence only, no padding (as today) |
| Advent door | 16 px door/gift art at the top-left corner | text and fill as today; doors 6/24 keep the gold outline |

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/tools/ui_assets.luau` | art pieces are required (extend) | 120 names incl. the 18 new |
| `UiAssets_Test.lua` | art pieces (extend) | count 34 → 43 |
| `UiAssets_Test.lua` | later feature art (new) | the 9 later `art_*` in `UiAssets.Pieces`, tint false, size 64×64 |
| `UiTheme_Test.lua` | batch 3 icon maps (new) | `StaffIcons` keys = `GameConfig.Staff.Roles` (3); `SentimentIcons` keys = `PricingView.SENTIMENT_KEYS` keys (4); `AdventIcons` door/special; all values in `ArtIcons`; `iconPieces("staffcashier")` → `art_staff_cashier`, `icon_employees`; `iconPieces("moodfair")` → `art_mood_fair`, `icon_moodfair` and `UiAssets.Pieces.icon_moodfair == nil`; `Icon.corner` 16, `cornerInset` 2 |

## Playtest (Studio, via playtester)
Hooks only via `execute_luau` (`StudioJoinHook`, `StudioUiHook` "press" full paths / "probe" / "skins" / "openmanager"). Batched per `cm2-task` (client UI only); queue while PC-22 is open.
0. Studio Source sizes of the changed scripts = disk; client viewport first (1x1 → art/layout/screenshot readings BLOCKED by PC-22; then verify the fallbacks per the table and run the Studio unit cases).
1. `skins`: `ready`/`total` (expect 120/120), reasons. TimedOut → read fallbacks; art readings BLOCKED, not FAIL.
2. Join (`StudioJoinHook` right after a fresh Play). `openmanager "employees"`: each `Staff_<role>.Name` `Icon` Image = its staff art (ImageColor3 white) or the tinted employees icon; `Name` Size unchanged (20 high).
3. `openmanager "pricing"`: each visible `Price_<id>.Sentiment` `Icon` = the mood art for that card's server sentiment, 16 px; Size 304×18 unchanged.
4. `press` `HudRailUI.Rail.AdventButton` (Advent phase): all 24 `Door_<n>` have `CornerArt` (Door_6, Door_24 = `art_advent_special`, others `art_advent_door`), 16 px at (2, 2); button size and `Text` unchanged.
5. `probe ""` 0 problems; desktop and phone screenshots of Employees, Pricing and Advent (BLOCKED while 1x1): door art never covers the door text.

## Acceptance
- `lune run tools/check.luau` PASS, tests = previous + 2 (2 extended); `ui_assets.luau check` ok; `status` 120 ok, 0 pending, 0 unresolved.
- Backlog (a)–(c) met; Studio 1–5 PASS or BLOCKED only for load timeout / PC-22.
- Files table committed, nothing from `raw/`; cut reproducible.

## Out of scope
Wiring the nine later icons; `ArtIcons` entries for them; Advent tinted fallback; staff icons elsewhere (world, HUD); phone-specific icon sizes.
