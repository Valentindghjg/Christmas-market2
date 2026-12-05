# CM2-SEASON2-c — Winter decor, New Year events, radio and winter UI pictures

Written by: `planner-high`, 2026-12-05. Pipeline `cm2-task`; branch `wip/CM2-SEASON2` (after f223c383). Everything below is decided; if something is missing the implementer stops and reports.

## Goal
In Winter the decor shop sells 4 Winter + 5 all-year items, three New Year events sell cash packs, the Advent tile hides, winter pictures fall back to today's look, a one-time toast greets the season, and the radio can switch lists.

## Source of truth
`docs/plans/CM2-SEASON2.md` S4, S9-S11, "Winter decor", "New Year events", "UI pictures", Final Accept c; DECISION_LOG 2026-12-05 SEASON2-D rulings; owner "Nein, noch rein"; no schema bump until 2026-12-10 09:00 CET.

## Implementer tier
Tier: L. Reason: changes the server's Decor.Buy on-sale gate (purchase validation) and the load tolerance of crate ids (Final Accept c7); raised from the filed M.

## Slice ruling (this plan)
Now (headless): c(1)-(4), (7), toast, art wiring with fallback, music switch with an EMPTY `WinterTrackIds`. Follow-up **CM2-SEASON2-c2** (owner or Studio): `WinterEnabled = true` after PC-51/52/53 + `art.luau verify` green (c6); 4 winter track ids (Studio `search_asset`, AUDIO rows); cut sheets 18-20 after PC-47 + picture upload PC entry; optional Q1 PC entry. Until c2 Winter never activates live (S2), so this slice merges safely.

## Skill checks
- security: season filter runs server-side before the gate force; no new remote, action or client authority.
- data: no bump, no new saved field; new ids only extend `DecorShop.Items` / `EventConfig.Events` (S4).
- game-design: packs about half the shop value; Winter ladder price and appeal strictly rising.
- gui: missing art never errors, falls back to today's glyph or card; toast at most once per session.
- localization: keys only, en + de, KID3 (toast ≤ 5 words, labels ≤ 3).
- luau-core: tests that set `MarketSeason.setCurrent` or config restore them (pcall wrapper).
- S11: no paid product touched; `robuxItems = {}` on every new event.

## Files
| File | New/Change | Purpose |
|---|---|---|
| shared `GameConfig`, `DecorShop`, `EventConfig`, `MarketSeason`, `MarketGoods`, `MusicSettings`, `UiTheme`, `Localization` | Change | Steps 1-8, 11 |
| server `Services/CompanyDecor.lua` | Change | Step 3 |
| client `AdventPanel`, `Music.client`, `WorldLabels.client` | Change | Steps 8-10 |
| `tests/studio/Cases/WinterShop_Test.lua` | New | 9 tests |
| 8 existing Cases (Tests table), `Playtest/Steps/Season.lua`, `Steps/Events.lua` | Change | Tests, step 108 |
| `docs/AUDIO.md`, `MODEL_INTEGRATION.md`, `art/OWNER_UI_PROMPTS.md` | Change | Step 12 |

## Data and config (all PROVISIONAL unless marked)
`GameConfig.DecorShop.Items`: add `season = "Christmas"` to MarketGiftPile, MarketSantaMailbox, MarketCarouselHorse, MarketChristmasPyramid; the other 5 get no field (all year). Append after MarketChristmasPyramid, in this order:
| id | price | sizeX | sizeZ | height | season | Overrides |
|---|---|---|---|---|---|---|
| WinterSnowLantern | 2000 | 4 | 4 | 4 | "Winter" | 2 |
| WinterIceSculpture | 15000 | 4 | 4 | 7 | "Winter" | 6 |
| WinterCountdownClock | 60000 | 4 | 4 | 12 | "Winter" | 12 |
| WinterSnowCastle | 90000 | 8 | 8 | 10 | "Winter" | 15 |
Overrides join `DecorAppeal.Overrides` after MarketChristmasPyramid. `Music.WinterTrackIds = {} :: { number }` after `TrackIds` (comment: 0 or 4 licensed ids, c2; empty = TrackIds).

`EventConfig.Events`: Advent4 `endsAt = 1798243200` (comment `2026-12-26 00:00 UTC (CM2-SEASON2 S9)`). Append, each `limit = 1`, `robuxItems = {}`:
| id | startsAt | endsAt | titleKey | item key | price | decor |
|---|---|---|---|---|---|---|
| NewYear | 1798243200 | 1798934400 | eventTitleNewYear | CountdownPack | 33000 | WinterCountdownClock 1, WinterSnowLantern 3 |
| IceFestival | 1798934400 | 1800144000 | eventTitleIceFestival | IceFestivalPack | 32000 | WinterIceSculpture 3, MarketSkateSign 2 |
| SnowGames | 1800144000 | 1801353600 | eventTitleSnowGames | SnowGamesPack | 50000 | WinterSnowCastle 1, MarketSnowyBench 3 |
Ruling: a decor id may recur across events (SkateSign, SnowyBench are in FairPack too); uniqueness per item only.

Strings (en / de, next to their key groups):
| key | en | de |
|---|---|---|
| decorNameWinterSnowLantern | Snow Lantern | Schneelaterne |
| decorNameWinterIceSculpture | Ice Swan Sculpture | Eisschwan |
| decorNameWinterCountdownClock | New Year Clock | Neujahrsuhr |
| decorNameWinterSnowCastle | Snow Castle | Schneeburg |
| eventTitleNewYear | New Year Fireworks | Neujahrs-Feuerwerk |
| eventTitleIceFestival | Ice Festival | Eisfest |
| eventTitleSnowGames | Snow Games | Schneespiele |
| eventItemCountdownPack | Countdown Pack | Countdown-Paket |
| eventItemIceFestivalPack | Ice Festival Pack | Eisfest-Paket |
| eventItemSnowGamesPack | Snow Games Pack | Schneespiele-Paket |
| eventDescCountdownPack | A clock and 3 lanterns. One per save. | Eine Uhr und 3 Laternen. Eins pro Spielstand. |
| eventDescIceFestivalPack | 3 ice swans, 2 skate signs. One per save. | 3 Eisschwäne, 2 Schlittschuh-Schilder. Eins pro Spielstand. |
| eventDescSnowGamesPack | A snow castle and 3 benches. One per save. | Eine Schneeburg und 3 Bänke. Eins pro Spielstand. |
| seasonWinterOpened | The Winter Market is open! | Der Wintermarkt ist offen! |

Art keys (no new `ArtIcons` entry: `UiAssets_Test` "art pieces" requires a cut piece for each; count stays 59):
- `UiTheme.PendingArt: {[string]: string}` (new, after `ArtIcons`): for each of the 16 `MarketGoods.Goods` entries `["good_" .. snake] = "art_good_" .. snake` (literal table, 16 lines, `MarketGoods` order); `eventnewyear = "art_event_newyear"`, `eventicefestival = "art_event_icefestival"`, `eventsnowgames = "art_event_snowgames"`.
- `UiTheme.IconFallback`: the 16 `good_<snake> = "gift"`; the 3 event names `= "event"`.
- `UiTheme.EventHeaderArt`: `NewYear = "eventnewyear"`, `IceFestival = "eventicefestival"`, `SnowGames = "eventsnowgames"`. `UiTheme.EventPackArt`: `CountdownPack = "art_event_newyear"`, `IceFestivalPack = "art_event_icefestival"`, `SnowGamesPack = "art_event_snowgames"`.
- `UiTheme.SeasonToastArt = "art_season_winter"` (after `VipToastArt`).
- Decor pictures keep today's `art_decor_<Id>` (DecorPicture, DecorShopPanel): cut names `decor_Winter*` CamelCase, not the design's snake names; no code change.

## Steps
1. **GameConfig**: the Data block above.
2. **DecorShop.lua**: require `MarketSeason` (no cycle). `Item` gains `season: string?`. `DecorShop.inSeason(id: unknown, season: unknown?): boolean` → item exists and `item.season` is nil or equals `s` (`season` nil → `MarketSeason.current()`, else `normalize`). `isOnSale(id, artRoot, force, season: unknown?)`: after `isItem`, `if not inSeason → false` (before `force`). `DecorShop.seasonItems(season: unknown?): { Item }`: in-season items, stable by price ascending. `isItem` stays season-free.
3. **CompanyDecor.view** iterates `DecorShop.seasonItems()`; `buy` unchanged (off-season id → `UnknownItem` via `decorOnSale`).
4. **EventConfig**: the Data block; update the header comment ("New Year events: CM2-SEASON2-c").
5. **MarketSeason.lua**: `function MarketSeason.showsAdvent(season: unknown): boolean` → `MarketSeason.normalize(season) ~= "Winter"`; `function MarketSeason.shouldToast(season: unknown, shown: boolean, ready: boolean): boolean` → `ready and not shown and MarketSeason.normalize(season) == "Winter"`.
6. **MarketGoods.icon**: when `goodId(speciesId, season)` is non-nil return `"good_" .. MarketGoods.Goods[speciesId].snake` (use the existing slot table, the one with `snake`); comment updated.
7. **UiTheme**: art keys above; `iconPieces` first value `ArtIcons[name] or PendingArt[name]`; `eventHeaderIcon` tests `art = (iconPieces(name))`, `art ~= nil and ready(art)`.
8. **MusicSettings.lua** (requires GameConfig if not yet): `function MusicSettings.listFor(season: unknown): string` → `"Winter"` when `season == "Winter"` and `#GameConfig.Music.WinterTrackIds > 0`, else `"Christmas"`; `function MusicSettings.trackIdsFor(season: unknown): { number }` → `WinterTrackIds` when `listFor(season) == "Winter"`, else `TrackIds`.
   **Music.client.lua**: require `MarketSeason`; Sounds `Track_n` (unchanged) plus `WinterTrack_n` for `WinterTrackIds`, same folder and preload; `sets = {Christmas = {loaded, rotation}, Winter = {...}}` with today's load check per list. `playLoop(sets)`: each iteration `set = sets[MusicSettings.listFor(MarketSeason.current())]`, empty rotation → `sets.Christmas`; one `rotationPos` per list; radio index into that set. The `MarketSeason` attribute change does `modeGeneration += 1`. Return early only if both rotations are empty. Studio hook adds `list`.
9. **AdventPanel.lua**: `isOpenPhase()` adds `and MarketSeason.showsAdvent(MarketSeason.current())`; ReplicatedStorage `MarketSeason` attribute change → `update`. Service, save and mini card (follows the rail button) untouched.
10. **WorldLabels.client.lua**: `TOAST_ART = {vipArrived = UiTheme.VipToastArt, seasonWinterOpened = UiTheme.SeasonToastArt}` replaces the `key == "vipArrived"` test in `showToast` (missing art: today's badge). `seasonToast()`: if `MarketSeason.shouldToast(current, shown, player CompanyReady == true)` → mark shown, `showToast(UiKit.localized("seasonWinterOpened"), false, "seasonWinterOpened")`; run on the ReplicatedStorage `MarketSeason` and player `CompanyReady` attribute changes and once at file end.
11. **Localization.lua**: the 14 keys, en and de.
12. **Docs**: AUDIO.md section "Winter tracks (CM2-SEASON2-c)": list empty, Winter plays `TrackIds` until c2 adds 4 ids under the existing creator rule. MODEL_INTEGRATION "step 107 WINTER_SHOP" → 108. OWNER_UI_PROMPTS Batch 20 agents line: "decor cells 4-7 are cut as `decor_<Id>` to match `art_decor_<Id>`".
13. **Step 108** (Playtest below); Season.lua header lists it.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| WinterShop_Test (new) | winter catalog | 4 rows = Data table, `DecorAppeal.itemPoints` = Overrides, `artPath` `Decor/<id>`, en + de names; 4 Christmas-only rows `season == "Christmas"`, 5 others nil |
| | season lists | `seasonItems("Winter")` ids = WinterSnowLantern, MarketSnowyBench, MarketFirewoodStack, MarketSkateSign, WinterIceSculpture, MarketLanternRow, MarketLightArch, WinterCountdownClock, WinterSnowCastle; `seasonItems("Christmas")` = today's 9 in order; in both: price and points strictly rising |
| | gate filters season first | force true: WinterSnowCastle in Christmas false, MarketGiftPile in Winter false, MarketSnowyBench true in both; `isItem("WinterSnowCastle")`; `setCurrent("Winter")` → `isOnSale("WinterSnowLantern", nil, true)` true (restore) |
| | crate ids known (c7) | all 13 ids: `AdventCalendar.isDecorItem`, `isDecorInventory({[id] = 1})`, `DecorFootprint.size(id) ~= nil` |
| | save keeps winter decor (c7) | state as SaveTolerance_Test `fresh()`, crate each Winter id 1, placements `{id = "decor:w_00000<i>", itemId, x = -30 + 12 * (i - 1), z = 0, yaw = 0}`: `SaveTolerance.hold` 0, no `unknownHeld`, crate and placements unchanged; control `WinterFuture = 1` → 1 |
| | new year calendar (c2) | `active`: 1798243199 Advent4, 1798243200 NewYear, 1798934400 IceFestival, 1800144000 SnowGames, 1801353600 nil; no overlap; new events `limit` 1, no robuxItems, en keys exist |
| | pack decor known (c2) | every event decor id `isDecorItem` and has a footprint; prices 33000, 32000, 50000 |
| | winter music (c3) | count 0 or `RADIO_SLOTS`; empty → `trackIdsFor("Winter") == TrackIds`, `listFor` Christmas; temporary `{11, 12, 13, 14}` (restore) → `[i] == 10 + i`, `listFor` Winter, Christmas still `TrackIds` |
| | pictures fall back (c4) | each good: `iconPieces("good_" .. snake)` = (`art_good_<snake>`, `icon_gift`), `icon_gift` piece exists, art not ready → tinted; `eventHeaderIcon("NewYear")` all-false "event", only `art_event_newyear` ready "eventnewyear"; `eventPackArt("CountdownPack")` all-false nil; `showsAdvent` Winter false, Christmas true; `shouldToast` true only (Winter, false, true) |
| DecorShop_Test | catalog matches the decision | `#items == 13`; IDS/PRICES gain the 4 Winter rows; rest unchanged |
| DecorShop_Test | ladder rises | loop over `seasonItems("Christmas")` and `seasonItems("Winter")` instead of `Items` |
| CompanyDecor_Test | summary rows when open | compare with `DecorShop.seasonItems("Christmas")` (9 rows) |
| CompanyDecor_Test | winter summary rows (new) | gate open, `setCurrent("Winter")`: 9 rows, Winter order; buy MarketGiftPile `UnknownItem`, cash same; WinterSnowLantern ok; restore |
| DecorPlacement_Test | every crate id has a footprint | `#ids` 35 → 39, `#expected` 25 → 29 (comment `CM2-SEASON2-c: + 4 Winter`) |
| EventCalendar_Test | schedule / dates | Advent4 `endsAt` `utcTime(2026, 12, 26, 0)`; `DEC_26 = 1798243200` replaces `DEC_27`: `active(DEC_26 - 1)` Advent4, `active(DEC_26).id == "NewYear"`; uniqueness check per item (ruling) |
| CompanyEvents_Test | the 3 tests using `DEC_27` | `AFTER_EVENTS = 1801353600 -- 2027-01-31 00:00 UTC, after SnowGames` replaces `DEC_27` |
| CompanyEvents_Test | sells the Countdown Pack (new) | clock 1798247000, cash 40000: buy ok, cash 7000, crate clock 1, lantern 3, `eventPurchases.NewYear.CountdownPack == 1`; second buy `PurchaseLimit` |
| CompanyRebirth_Test | winter decor returns to the crate (new) | eligible env, `decorPlacements = { decorEntry("decor:castle", "WinterSnowCastle", -20) }`, confirm ok → `decorInventory.WinterSnowCastle == 1`, no placements |
| MarketGoods_Test | the two `"gift"` asserts | `"good_firewood_bundle"` |
| Localization_Test | KID3 | `seasonWinterOpened = true` in `TOAST_KEYS` |
`Steps/Events.lua`: `AFTER_EVENTS` replaces `DEC_27` in the three "after the event" blocks, messages "on Dec 27" → "after Jan 31". Any other test that hard-codes the shop count 9, crate 25, footprint 35 or event count 4 takes the new number with the comment `CM2-SEASON2-c: + 4 Winter` (+3 events); nothing else in it changes. Expected count: **1820/1820** (1808 + 9 WinterShop + 3 new elsewhere).

## Playtest (Studio, via playtester; Studio down now: queue it)
Step **108 WINTER_SHOP** (needs 03) in `Steps/Season.lua` after 109; `layoutOf` and `freeSpot` copied from `Steps/DecorPlace.lua`.
1. `pauseCustomers true`, `decorClear`, `eventReset`, `decorCrate {MarketGiftPile, 1}`, `Decor.Place` at `freeSpot(layoutOf(snap), "MarketGiftPile", 0, 26, -26)` → `Decor_<placementId>` within 10 s; `setProgression {cash = 40000}`.
2. `marketSeason{force="Winter"}` → attribute Winter within 5 s; `decorGate{open=true}`; summary `decorShop.items` ids = the Winter list (9, in order); `Decor.Buy MarketGiftPile` → `UnknownItem`.
3. `eventNow{at = 1798247000}` → `EventId` NewYear; row CountdownPack Cash 33000 bought 0; `Event.Buy` ok → cash 7000, clock +1, lantern +3; again `PurchaseLimit`.
4. The GiftPile placement is still in `decorPlacements` and its model exists.
5. Always (also on failure): clear `eventNow`, `decorGate`, `marketSeason` (Christmas within 5 s), `eventReset`, `pauseCustomers false`.
Manual (phone, forced Winter): 4 new decor cards (no picture is PASS), Advent tile and mini card hidden, event title "New Year Fireworks" with the flat glyph, toast once.
Folded into SEASON2's final gate: 109 alone, then smoke + 108, then the full run (incl. Events step with `AFTER_EVENTS`, 106, 107).

## Acceptance
- `lune run tools/check.luau` green, **1820/1820**; schema 33, `SaveMigration_Test` untouched; no new remote, action or paid product.
- Final Accept c (1)-(5), (7) headless ((3) with the empty list); (6), track ids, picture cut: c2. Rebirth covers the winter decor (RB5 test); no other new state.

## Out of scope
c2 items (slice ruling); Robux shop; German winter texts; events after 2027-01-31 (Q3).

## Time vs freeze (Sun 2026-12-06 12:00 CET)
About 3 h implement + 1 h review: headless green by the freeze is realistic. c2 waits on the owner (PC-51/52/53 by 12-17, PC-47 by 12-15) and Studio.

## Amendment 1 (2026-12-05)
`planner-high`, after the implementer stopped before Tests. Steps 1-13 stand as built.

**A1 UiAssets_Test "decor pictures"** (option a): `#ids` 35 → 39; loop `index = 1, 29`; skip an id when `DecorShop.item(id)` is non-nil with `season == "Winter"` (require `DecorShop` from Shared); comment `CM2-SEASON2-c: + 4 Winter, no picture until c2 cuts sheets 18-20 (c2 drops the skip)`. (b) rejected: c2's cut would turn it red. (c) rejected: no self-drawn art. No new test.

**A2 Step 92b** (`Steps/DecorPlace.lua` `lookBody`): the Winter `.rbxm` files are not under `assets/art/rbxm/Decor` (source and previews only; PC-53 builds and commits them), so `missingArt` would fail. Ruling: also skip an id whose `DecorShop.item(id)` has `season == "Winter"` while `GameConfig.MarketSeason.WinterEnabled ~= true`; check `#ids == (if winterOn then 38 else 34)`, message `"%d decor ids, expected %d"`. Header 92b line adds "Winter ids join once WinterEnabled (c2)". c6 ties WinterEnabled to the models, so from c2 on 92b covers them and a missing model fails.

**A3 Implementer decisions** (all accepted):
| Decision | Ruling |
|---|---|
| `seasonItems` ties by config index | Accept (stable, deterministic) |
| `makeSounds`/`loadSet`, `playingList` in the hook | Accept |
| Toast deferred on `MarketSeason`, direct on `CompanyReady` | Accept (the module's own listener updates `current()` first) |
| Step 108 season reset in `pcall`, `eventReset`/unpause after, error re-raised | Accept |
| `Season.lua` header | Accept |
| `season: string?` | Accept |

**A4 Remaining steps**: the whole Tests table (unchanged) plus A1; `Steps/Events.lua` `AFTER_EVENTS`; A2. Expected **1820/1820** (A1 and A2 add no test).

**A5 Studio**: 108 queued with SEASON2's final gate; 92b runs in the full run with 34 ids (as before); 38 after c2. Follow-up filed: **CM2-SEASON2-c2** (backlog 48c2, index row 18).
