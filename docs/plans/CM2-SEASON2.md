# CM2-SEASON2 — Post-Christmas season design (CM2-SEASON2-D)

Written by: `planner-high`, 2026-12-05. Design doc; each subtask gets its own plan from it. OWNER DECIDED: DECISION_LOG 2026-12-04 "post-Christmas season, rebirth …"; every value here is PROVISIONAL unless marked. Rulings S1-S12: DECISION_LOG 2026-12-05 "planner-high: CM2-SEASON2-D rulings".

## Goal
From 2026-12-26 00:00 UTC the market is a winter / New Year market: 16 winter goods instead of trees, winter decor on sale, New Year events, winter wording and pictures. Progress, staff, HQ, lot, owned decor and money stay. Live before 25.12, flipped by the calendar (OWNER DECIDED).

## Implementer tier
Tier: L (this design; docs only). Subtask tiers in "Subtasks".

## Skill checks
- roblox-data: no new saved field, no bump (S4); season from server time, never saved.
- roblox-game-design: sources unchanged (same wholesale, retail, unlocks); new sinks at the DECORECON ladder prices.
- roblox-localization: new player text only as keys (`Localization.lua`, `LocalizationWinter.lua`), English only.
- roblox-networking / security: no new remote; season = replicated attribute; decor and packs via the validated `DecorShop` / `Event.Buy` paths.
- cm2-modeling / roblox-building: original cm2-kit models, ArtPalette keys, provenance, previews, MODEL_INTEGRATION budgets.

## Rulings
**S1 Season window and switch.** `GameConfig.MarketSeason` (not "Season": G17 pass). Windows: Christmas until 2026-12-26 00:00 UTC (`1798243200`), Winter from then, open-ended (a later update appends the next window); server time like Advent. `src/shared/MarketSeason.lua`: `scheduled(now)` (last window with `startsAt <= now`; NaN/inf → `Default`), `active(now, ready, force)`. The server publishes `ReplicatedStorage` attribute `MarketSeason` ("Christmas" / "Winter") every `RefreshSeconds = 5` (like `publishEvent`), so running servers flip live.
**S2 Readiness gate.** Winter becomes active only if `MarketSeason.WinterEnabled == true` AND all 16 models `ArtAssets/Goods/<GoodId>` exist; else the server stays Christmas and logs `[SEASON] WinterNotReady <first missing path>` once. `WinterEnabled` ships `false` and is set `true` by SEASON2-c after the models are uploaded and `art.luau verify` is green, so no good sells without its model; late art means "Christmas continues".
**S3 Slots keep everything but the look.** The 16 `SpeciesOrder` ids stay the save keys; wholesale, retail benchmark, sizes, rarity, `requiredHqLevel`, unlock order, quests, money paths unchanged (planner default kept: no stock, order, sale or quest path reads a name). Only name, short name, model, picture, label and wording change per season. Robux special trees (`FrostcrownFir`, `HollyberrySpruce`, event trees) are not slots: they stay trees in every season.
**S4 Save: no change, no schema bump (amended 2026-12-05: the chain is at 33, CM2-REBIRTH's; SEASON2 keeps it).** Proof: season not saved (S1); stock and orders keep species ids (S3); new decor ids join `DecorShop.Items`, so `AdventCalendar.isDecorInventory` and placement accept them (CM2-DECO1 precedent, no bump); new event ids fit `eventPurchases` (`MaxEvents = 64`); radio keeps the saved `musicTrack` 0-4 (S10). CM2-REBIRTH took schema 33. Publish with "Restart servers for updates" (B6b): no old server meets a winter decor id.
**S5 Goods.** One model per good, `ArtAssets/Goods/<GoodId>` (Medium native, own base so it stands on a display spot), sizes by scale `GoodsScale = {Small = 0.8, Medium = 1.0, Large = 1.25}` (PROVISIONAL) for Display and Pickup; Carried, NpcCarried and Roof scale to the primitive tree height as `TreeArt.artScale` does today. Envelope: Medium ≤ 6 x 6, 4-9 studs high, inside the tree stocking radius. Tier A (goods for sale). Optional child `WrapOverlay` (hidden) for the netted look (S7).
**S6 Lookup.** `src/shared/MarketGoods.lua`: `goodId(speciesId, season): string?` (nil for Christmas and non-slots), `name(speciesId, season)` (Christmas `displayName`, Winter key `goodName<GoodId>`), `shortName` (key `goodShort<GoodId>`, else `name`), `artPath(speciesId, sizeId, season)` (`Goods/<GoodId>` or `TreeArt.path`), `artScale(role, sizeId, season, artHeight)`, `icon(speciesId, season)` (Winter: `UiTheme.ArtIcons` key `art_good_<snake_id>`, fallback glyph `gift`). All species names and tree art paths in `src` use it.
**S7 Netting machine = wrapping in Winter.** Same mechanic, timings and bonuses; in Winter `NetLook` does not squeeze a good and shows its `WrapOverlay` if present, else no change; texts via S8.
**S8 Wording.** New module `src/shared/LocalizationWinter.lua` (en overrides only; DE unchanged, not shown at launch); `Localization.setSeason(season)` and `Localization.get` look up the override first while Winter. Rule: in Winter every en key whose text contains "tree" or "Christmas" (case-insensitive) has an override, except an allowlist: `shop*` (paid product texts stay, S11), `eventTitleAdvent*`, `eventItem*`/`eventDesc*` of Advent packs, `decorName*`, `advent*`, `sessionAdvent*`. Noun: "item(s)"; fixed: `supplier`/`tabSupplier` "Winter Supplier", `promptNet`/`netHint` "Wrap it!", `landNetTitle` "Wrapping Machine", `lotSignDefault` "Winter Market", `mapWelcome` "Winter Market Village", label `goodLabel` "%s · %s · $%d" (no ft). Panels open at the flip refresh on their next open (PROVISIONAL).
**S9 Christmas-only things after the switch.** Advent: HUD tile and panel hidden in Winter (service and save unchanged). Advent4 `endsAt` moves to 2026-12-26 00:00 UTC (`1798243200`, was PROVISIONAL 12-27) so the first winter event starts with the season. Village tree landmark, snow, snowstorm, cocoa, daily rewards, quests, staff: unchanged. Wording: S8. Events are date-driven and ship only with c.
**S10 Radio.** `GameConfig.Music.WinterTrackIds`: 4 ids from Roblox's licensed audio library without Christmas lyrics or jingle bells, agent-picked (owner rule 2026-12-03), provenance `docs/AUDIO.md`; Winter plays index i of it; labels stay; empty → today's tracks.
**S11 Robux shop unchanged.** No paid product is added, removed, repriced or hidden by this season (approval boundary); premium decor of DECORECON-b stays on sale all year.
**S12 Studio hook.** `StudioTestService` command `marketSeason(arg)`: `{force = "Christmas" | "Winter"}` overrides the active season (bypasses S2; missing goods use the primitive fallback), `{clear = true}` returns to the calendar; both republish the attribute at once.

## The 16 goods (S3, S5; names and models PROVISIONAL)
| # | Slot | HQ | GoodId | Name | Short | Model |
|---|---|---|---|---|---|---|
| 1 | DouglasFir | 1 | FirewoodBundle | Firewood Bundle | Firewood | logs, rope, wood rack |
| 2 | FrasierFir | 1 | WoolScarf | Wool Scarf | — | scarves on a coat stand |
| 3 | NobleFir | 1 | SnowShovel | Snow Shovel | — | two shovels in a crate |
| 4 | BlueSpruce | 1 | WoodenSled | Wooden Sled | — | sled, red runners, on a stand |
| 5 | BalsamFir | 2 | KnitMittens | Knitted Mittens | Mittens | mitten pairs on a peg board |
| 6 | NorwaySpruce | 2 | SnowBoots | Snow Boots | — | boots on a shoe rack |
| 7 | EasternWhitePine | 2 | IceSkates | Ice Skates | — | skates hanging on a post |
| 8 | ConcolorFir | 2 | Snowshoes | Snowshoes | — | crossed snowshoes on a post |
| 9 | SerbianSpruce | 3 | WinterJacket | Winter Jacket | Jacket | jacket on a mannequin |
| 10 | NordmannFir | 3 | Toboggan | Toboggan | — | toboggan on a stand |
| 11 | KoreanFir | 3 | SkiSet | Ski Set | — | skis and poles in a rack |
| 12 | SpanishFir | 3 | Snowboard | Snowboard | — | board on a stand |
| 13 | GoldenSpruce | 4 | SparklerBox | Sparkler Box | Sparklers | sparkler box, glow part |
| 14 | BlueIceCypress | 4 | RocketBundle | Rocket Bundle | Rockets | rockets in a bucket |
| 15 | WeepingBlueAtlasCedar | 4 | FireworkFountain | Firework Fountain | Fountain | fountain cones on a crate |
| 16 | GiantNobleFir | 4 | FireworkBattery | Grand Firework Battery | Fireworks XL | tube battery on a pallet |

Keys: `goodName<GoodId>` for all 16, `goodShort<GoodId>` only where the column is set (fits the 264 px plaque like `SpeciesShortNames`). Customers keep their species and size choice; they carry the good (NpcCarried) and cars take it on the roof (Roof).

## Winter decor (cash, `DecorShop.Items`; S4; prices and points follow the DECORECON ladder)
Items get `season = "Christmas" | "Winter" | nil` (nil = all year); `DecorShop.isOnSale` adds "item season is nil or the active season"; `DecorShop.isItem` stays season-free (crate validation). Christmas-only: MarketGiftPile, MarketSantaMailbox, MarketCarouselHorse, MarketChristmasPyramid. All year: MarketSnowyBench, MarketFirewoodStack, MarketSkateSign, MarketLanternRow, MarketLightArch. Owned and placed decor stays and keeps its appeal in every season.
| Id (new, Winter) | Price | `DecorAppeal.Overrides` | sizeX x sizeZ x height (PROVISIONAL) | Name (`decorName…`) |
|---|---|---|---|---|
| WinterSnowLantern | 2,000 | 2 | 4 x 4 x 4 | Snow Lantern |
| WinterIceSculpture | 15,000 | 6 | 4 x 4 x 7 | Ice Swan Sculpture |
| WinterCountdownClock | 60,000 | 12 | 4 x 4 x 12 | New Year Clock |
| WinterSnowCastle | 90,000 | 15 | 8 x 8 x 10 | Snow Castle |
Winter shop: 9 items on the same 9 ladder steps (DECORECON R1).

## New Year events (EventConfig, sorted, not overlapping; prices about half the pack's shop value, CM2-45c R2; all PROVISIONAL; `limit = 1`, `robuxItems = {}`)
| id | startsAt → endsAt (UTC) | titleKey / title | Pack key / name | Pack decor | Price |
|---|---|---|---|---|---|
| NewYear | 1798243200 (2026-12-26) → 1798934400 (2027-01-03) | eventTitleNewYear "New Year Fireworks" | CountdownPack "Countdown Pack" | WinterCountdownClock 1, WinterSnowLantern 3 | 33,000 |
| IceFestival | 1798934400 → 1800144000 (2027-01-17) | eventTitleIceFestival "Ice Festival" | IceFestivalPack "Ice Festival Pack" | WinterIceSculpture 3, MarketSkateSign 2 | 32,000 |
| SnowGames | 1800144000 → 1801353600 (2027-01-31) | eventTitleSnowGames "Snow Games" | SnowGamesPack "Snow Games Pack" | WinterSnowCastle 1, MarketSnowyBench 3 | 50,000 |
Descriptions `eventDesc<PackKey>` as CM2-45c ("N decorations. One per save."). None after 2027-01-31 (Q3).

## UI pictures (owner, ChatGPT; `docs/art/OWNER_UI_PROMPTS.md` Batches 18-20, PC-47; renumbered 2026-12-05, SHOPAPPEAL holds 15-17)
| Sheet | Grid | Content | Art keys |
|---|---|---|---|
| `icon_sheet_18.png` | 4×2, 1536×1024 | goods 1-8 | `art_good_<snake_id>` (e.g. `art_good_firewood_bundle`) |
| `icon_sheet_19.png` | 4×2 | goods 9-16 | same |
| `icon_sheet_20.png` | 4×2 | 3 event emblems, 4 winter decor, 1 season emblem | `art_event_newyear`, `art_event_icefestival`, `art_event_snowgames`, `art_decor_<snake_id>`, `art_season_winter` |
Cut with `tools/ui`; upload owner-only (PC entry by c). Fallback until uploaded: goods `gift` glyph, events today's flat glyph, decor today's card look (CM2-EVENTART pattern). The season emblem shows in the one-time toast `seasonWinterOpened` "The Winter Market is open!".

## Subtasks (re-split: SEASON2-b → b1 and b2, new SEASON2-m)
| ID | Tier | Depends | Builds |
|---|---|---|---|
| SEASON2-a | L | SEASON2-D | S1, S2, S3, S6, S7, S8, S12; winter strings and goods names |
| SEASON2-b1 | MODEL | SEASON2-D | goods 1-8 |
| SEASON2-b2 | MODEL | SEASON2-D | goods 9-16 |
| SEASON2-m | MODEL | SEASON2-D | 4 winter decor |
| SEASON2-c | M | a, b1, b2, m, PC-47 (pictures optional: fallback) | decor seasons and items, events, S9 Advent hiding and Advent4 end, S10 radio, pictures wiring, toast, `WinterEnabled = true` |
Order on `wip/CM2-SEASON2` (from `main`): a ∥ b1 ∥ b2 ∥ m → c. b1, b2, m each file their upload PC entry when green; uploads by Thu 2026-12-17 so c and the full run fit the publish by Sun 2026-12-20. Missed: publish with `WinterEnabled = false` (Christmas continues), c follows as a hotfix.

## Files
| Subtask | New | Change |
|---|---|---|
| a | shared `MarketSeason`, `MarketGoods`, `LocalizationWinter`; Cases `MarketSeason_Test`, `MarketGoods_Test`; `Playtest/Steps/Season.lua` | GameConfig (appended `MarketSeason`), Localization (tail: `setSeason`, `get` hook, good keys), NetLook, WorldService (`buildTree`), main.server, StudioTestService, WorldLabels, SupplierTab, PricingTab, StockingMode, LotStatsView, PricingView, main.client, RunPlaytest (step 109) |
| b1/b2 | `assets/art/{source,rbxm,previews}/Goods/` | MODEL_INTEGRATION (Goods contract), provenance, ArtPalette keys |
| m | `assets/art/{source,rbxm,previews}/Decor/Winter*` | MODEL_INTEGRATION, provenance |
| c | `tests/studio/Cases/WinterShop_Test.lua` | GameConfig (DecorShop items + `season`, DecorAppeal, `DecorFootprint` sizes, `Music.WinterTrackIds`, `WinterEnabled`), DecorShop, EventConfig, Localization, UiTheme (ArtIcons), EventShopPanel, DecorShopPanel, AdventPanel / UiController (tile), Music.client, `docs/AUDIO.md`, `tools/ui` ART_NAMES, `assets/ui`, Steps/Season.lua (step 108) |
**Shared with the wip chain** (GAMEPAD, DECORECON-b, G9d-b, 32/33b): GameConfig, Localization, UiTheme, WorldService, StudioTestService, StockingMode, UiController, main.server, RunPlaytest, `tests/headless/run.luau`. New logic goes in the new modules; shared files get appended blocks or call-site swaps only. After each chain merge rebase `wip/CM2-SEASON2` onto `main` (chain side wins, SEASON2 hunk re-applied); SEASON2 merges after 32/33b (step 4).

## Final Accept (copied into the backlog entries)
- **a:** (1) `MarketSeason.scheduled(1798243199) == "Christmas"`, `(1798243200) == "Winter"`, NaN/inf → Default; `active` returns Christmas when not ready, the forced value when forced; (2) catalog test: 16 slots, both seasons: wholesale, benchmark, rarity, `requiredHqLevel`, order identical; each Winter slot has a distinct GoodId, a `goodName` key and `artPath == "Goods/<GoodId>"`; Christmas paths equal `TreeArt.path`; non-slot species (FrostcrownFir) unchanged in Winter; (3) string test: in Winter no en text outside the S8 allowlist contains "tree" or "Christmas"; (4) schema stays 33 (no SEASON2 bump), no new remote, `SaveMigration_Test` untouched and green; (5) step 109 SEASON_FLIP: `marketSeason{force="Winter"}` → attribute Winter within 5 s, a placed display model has `TreeArtPath = Goods/<GoodId>`, label reads the good name, order, receive, place, sell pays the Christmas cash, `{clear=true}` → trees again; smoke plus that step.
- **b1 / b2:** 8 models each at `Goods/<GoodId>` within the S5 envelope, tier A, `WrapOverlay` child hidden, provenance and previews, `art.luau verify` green, upload PC entry filed; no live sale before c sets `WinterEnabled`.
- **m:** 4 decor models at `Decor/<id>` within the table's envelopes, provenance, previews, verify green, upload PC entry.
- **c:** (1) DecorShop test: in Winter exactly the 9 Winter/all-year items are on sale, ordered by price, appeal strictly rising; in Christmas the 9 of today; all 13 ids pass `isDecorInventory`; (2) EventCalendar tests: `active` at each boundary (1798243199 → Advent4, 1798243200 → NewYear, 1798934400 → IceFestival, 1800144000 → SnowGames, 1801353600 → nil), no overlap, every pack decor id known; (3) Music test: Winter index i plays `WinterTrackIds[i]`, empty list → today's tracks; (4) pictures wired with fallback, missing art never errors; (5) `WinterEnabled = true` only with all 20 Goods/Decor models present (verify log); (6) step 108 WINTER_SHOP: forced Winter shows the decor shop with the 4 new items, the Advent tile hidden, `eventNow{at = 1798247000}` shows "New Year Fireworks" with the Countdown Pack, buying it puts 1 clock and 3 lanterns in the crate, a placed Christmas decor stays; phone check; full run at the merge; (7) the 4 Winter decor ids are in `DecorShop.Items` (`AdventCalendar.isDecorItem`) and have a `DecorFootprint.size`, so `SaveTolerance` never holds them as unknown on load (test: a save with each id in the decor inventory and placed loads with nothing held).

## Open owner questions (none blocks the defaults)
- Q1 Creator Hub name and icon at the switch (PC entry by c): default keep "Christmas Tree Village", optional subtitle "Winter Market".
- Q2 Fireworks after New Year: default sold all winter.
- Q3 What follows 2027-01-31 (more events, spring season): default nothing until the owner asks.
- Q4 Robux special and event trees in Winter: default unchanged (S3, S11).

## Out of scope
Rebirth (CM2-REBIRTH, schema 33), delivery van, visits, the G17 season pass, Robux shop changes, German winter texts.
