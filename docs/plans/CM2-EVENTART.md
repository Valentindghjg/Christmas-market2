# CM2-EVENTART — Cut and wire the Batch-13 event pictures

Written by `planner` (Opus 5.5) 2026-12-04. Pipeline `cm2-task`. Everything below is decided.

## Goal
The event window (header and pack rows), the community pop-up and the VIP toast show the owner's Batch-13 pictures; a screen whose key has no uploaded image keeps today's look.

## Source of truth
Backlog entry CM2-EVENTART and PC-43 (`docs/CLAUDE_BACKLOG.md`); `docs/art/OWNER_UI_PROMPTS.md` Batch 13 (table order, file names); DECISION_LOG "post-Christmas season, rebirth …" (last bullet) and 2026-12-03 "art uploads run by the owner in batches"; precedent CM2-OWNEDART (cut commit 86b669e alone, then wiring).

## Implementer tier
Tier: M. Reason: client wiring in five files (UiKit header band, three screens, UiTheme layout) plus the art cut; no save, money, remote or server change.

## Phases
| Phase | Steps | Needs | Commit alone? |
|---|---|---|---|
| A | A1-A3 cut | the sheet (present) | **Yes**: art only (cut row, 6 PNGs, manifest), like 86b669e; `UiAssets.lua` unchanged, no runtime effect. After the commit the reviewer tells the chat „Batch 13 geschnitten“ (PC-43 starts). |
| B | B1 generate | PC-43 done (6 `imageId` in `assets/ui/uploads.json`) | with B2-B7 |
| B | B2-B7 wiring | nothing (every branch falls back) | B2-B7 may be implemented before PC-43 if time runs short before the freeze; B1 then follows in its own commit |

Owner upload command (PC-43, already filed; works without any asset IDs, it uploads every manifest PNG whose sha differs from `uploads.json`), PowerShell in the project folder with `ROBLOX_OPEN_CLOUD_API_KEY` and `CM2_ART_CREATOR` set:
`lune run tools/ui/ui_assets.luau upload; lune run tools/ui/ui_assets.luau status`

## Skill checks
- gui: phone first (844x390); a new element must not overlap any element shown at the same time; reflow, do not shrink text below the 12 px floor; hit areas stay ≥ 44 px (pictures are not buttons).
- gui: UI only shows state; no new remote, no authority in the client.
- localization: no new player text; pictures carry no text.
- luau-types: new layout field typed (`picture: Box?`); pure functions in `UiTheme` take a `ready` callback so headless tests need no Studio.
- collaboration: art provenance stays the owner's (cut_raw `ART_SOURCE`); raw sheet never staged, moved or renamed.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `tools/ui/cut_raw.py` | Change | A1: one `SOURCES` row |
| `assets/ui/png/art/{event_candlelight,event_frost,event_fair,event_christmaseve,community_boost,vip_guest}.png` | New | A2 output |
| `assets/ui/manifest.json` | Change | A2 output (6 entries) |
| `src/shared/UiAssets.lua` | Change | B1 generate only |
| `src/shared/UiTheme.lua` | Change | B2 maps, functions, community layout |
| `src/client/UiKit.lua` | Change | B3 `headerBand` icon override |
| `src/client/EventShopPanel.lua` | Change | B4 |
| `src/client/CommunityPopup.client.lua` | Change | B5 |
| `src/client/WorldLabels.client.lua` | Change | B6 toast |
| `tests/studio/Cases/UiTheme_Test.lua`, `UiAssets_Test.lua` | Change | tests |

## Steps
**A1** In `SOURCES`, after the `icon_sheet_12.png` row, add:
`{"file": "icon_sheet_13.png", "cols": 3, "rows": 2, "low": 128, "high": 235, "min_part": 100, "names": ["event_candlelight", "event_frost", "event_fair", "event_christmaseve", "community_boost", "vip_guest"]}`. No `LAYOUTS` entry: icon mode, 256×256, logical 64×64 like every other icon (tool canvas; supersedes the backlog's 1024).
**A2** `python tools/ui/cut_raw.py` from the repo root; `lune run tools/ui/ui_assets.luau check` → ok. `git diff --stat` must show only the 6 new PNGs, the manifest and `cut_raw.py`; any other changed PNG → stop and report.
**A3** Look at each of the 6 PNGs: one whole motif, transparent background, no cut-off glow, no neighbour bits. `CUT_CELL_EMPTY` or a broken piece → stop and report (no threshold tuning by the implementer). Commit `art: cut Batch-13 event pictures from sheet 13 (CM2-EVENTART)`; stage only the files of A2, never `assets/ui/raw/`.

**B1** (after PC-43) `lune run tools/ui/ui_assets.luau generate`; the 6 `art_*` keys appear in `UiAssets.lua`.
**B2** `UiTheme.lua`:
- `ArtIcons` (block comment `-- CM2-EVENTART`): `eventadvent1 = "art_event_candlelight"`, `eventadvent2 = "art_event_frost"`, `eventadvent3 = "art_event_fair"`, `eventadvent4 = "art_event_christmaseve"`; `IconFallback`: the same four names → `"event"`.
- `UiTheme.EventHeaderArt = { Advent1 = "eventadvent1", Advent2 = "eventadvent2", Advent3 = "eventadvent3", Advent4 = "eventadvent4" }` (event id → icon name).
- `UiTheme.EventPackArt = { CandlelightPack = "art_event_candlelight", FrostPack = "art_event_frost", FairPack = "art_event_fair", ChristmasEvePack = "art_event_christmaseve" }`.
- `UiTheme.CommunityArt = "art_community_boost"`, `UiTheme.VipToastArt = "art_vip_guest"`.
- `function UiTheme.eventHeaderIcon(eventId: any, ready: (piece: string) -> boolean): string`: name = `EventHeaderArt[eventId]` (only for a string id); if name and `ready(ArtIcons[name])` → name; elseif `ready("art_tile_event")` → `"tileevent"`; else `"event"`.
- `function UiTheme.eventPackArt(itemKey: any, ready: (piece: string) -> boolean): string?`: the `EventPackArt` key when it exists and `ready(key)`, else nil.
- `communityPopupLayout(m: Metrics, picture: boolean?)`; type `CommunityPopupLayout` gains `picture: Box?`. With `picture == true`: `ph = ch - 74`; `picture = box(0, 26, ph, ph)`; `body = box(ph + 8, 26, cw - ph - 8, ch - 74)`. Without it: unchanged, `picture = nil`.
**B3** `UiKit.headerBand`: a local `currentIcon(): string?` returns `title:GetAttribute("HeaderIcon")` when it is a non-empty string, else `iconName`; every `iconName` use inside `applyBand` (the `iconReady` line and both `setIcon` calls) uses `currentIcon()`; connect `title:GetAttributeChangedSignal("HeaderIcon")` to `refresh`. Callers that never set the attribute behave as today.
**B4** `EventShopPanel.lua` (require `UiSkins` from `script.Parent` like UiKit does; `ready = function(p) return UiSkins.content(p) ~= nil end`):
- `renderRows`: `title:SetAttribute("HeaderIcon", UiTheme.eventHeaderIcon(if type(event) == "table" then event.id else nil, ready))` before the early return too.
- `buildRow`: `local art = UiTheme.eventPackArt(key, ready)`; when set: `ImageLabel` `Picture`, Size 52×52 (ROW_HEIGHT 64 minus 2×6 padding), Position (0, 0), `BackgroundTransparency = 1`, `ScaleType = Fit`, `Image = UiSkins.content(art)`; `nameLabel`/`info` move right by 60 (Position x 60, width `-(BUY_WIDTH + 8 + 60)`). Without art: today's row exactly.
- `UiSkins.onReady(renderRows, panel)`.
**B5** `CommunityPopup.client.lua` (require `UiSkins`): an `ImageLabel` `Picture` (transparent, `ScaleType = Fit`, Visible false) in `panel`. Keep the last metrics in a local; `relayout()` = `content = UiSkins.content(UiTheme.CommunityArt)`, `layout = UiTheme.communityPopupLayout(m, content ~= nil)`, then as today (hide or `applyLayout`); `applyLayout` sets `Picture` box, `Image` and `Visible = placed.picture ~= nil`. `UiKit.onLayout` stores metrics and calls `relayout`; `UiSkins.onReady(relayout, panel)` (no-op before the first metrics).
**B6** `WorldLabels.client.lua` (require `UiSkins` if absent): `ImageLabel` `VipBadge` in `toast`, size `UiStyle.ToastBadge.size` square, AnchorPoint (0, 0.5), same Position as `toastBadge`, transparent, `ScaleType = Fit`, Visible false. `showToast(text, isError, key: string?)`: `local vip = if isError ~= true and key == "vipArrived" then UiSkins.content(UiTheme.VipToastArt) else nil`; `VipBadge.Visible = vip ~= nil` (Image = vip); `toastBadge.Visible = not toastErrorBadge.Visible and vip == nil`. The Notify handler passes `message.key`; other callers unchanged.
**B7** No new string, key, remote or config value.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| UiTheme_Test | "event art maps (CM2-EVENTART)" | all ready: Advent1-4 → `eventadvent1`-`4` with `ArtIcons` = candlelight/frost/fair/christmaseve keys; only `art_tile_event` ready → `"tileevent"`; none ready → `"event"`; `"Advent9"`, nil, 5 → never `eventadvent*`; `eventPackArt` 4 keys ready → their key, not ready → nil, `"CashBundle"` → nil |
| UiTheme_Test | "community popup with picture (CM2-EVENTART)" | over the existing community metrics loop with `picture = true`: picture present, no overlap with title, body, join, claim, close; `body.w >= 200`, `body.h >= 30`; `picture = nil` layout equals today's boxes |
| UiAssets_Test | "Batch 13 keys (CM2-EVENTART)" (B1) | the 6 `art_*` keys exist in `UiAssets` |
Expected count: previous total + 3, 0 failed.

## Playtest (Studio, via playtester; desktop 1564x730, after B1)
1. Smoke run. Open the event window: `Title` attribute `HeaderIcon` = `eventadvent<N>` for the running id, its `Icon` image = that key's content; the running pack row has `Picture` 52×52.
2. Test hook `eventNow {at}` to a time inside each of Advent1-4 (`EventConfig.Events` startsAt + 3600): header attribute and pack `Picture` follow (all four ids).
3. Community pop-up: gui attribute `StudioCommunityPopupSeconds = 1` on ScreenGui `CommunityUI`: `Picture` visible, `Body` `TextFits` true.
4. Hook `vipSpawn`: on `vipArrived` `VipBadge` visible, sage badge hidden; the next other toast: sage badge back, `VipBadge` hidden.
5. F9 has no `[UiSkins] … failed`; `probe ""` 0 (fallback proven headless).
Phone 844x390: in the CM2-RC10 phone check (8).

## Acceptance
- Phase A: `ui_assets.luau check` ok; `lune run tools/check.luau` PASS; only A2 files committed.
- Phase B: `lune run tools/check.luau` PASS (count above), `ui_assets.luau check` ok, ui_scan 0; client only (no server, remote, save, schema change); Playtest 1-5 PASS. Not green by the freeze (Sun 2026-12-06 ~12:00 CET) → Phase B goes to `wip/CM2-EVENTART`; Phase A stays on `main` (art files only, harmless).

## Out of scope
New text, other art, the storm banner, phone tuning beyond RC10 check (8).
