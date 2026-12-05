# CM2-SEASON2-a — Season switch and goods catalog core

Written by `planner-high` 2026-12-05 on `wip/CM2-SEASON2` (design 101ff40 + `main` 818e0bc); pipeline `cm2-task`.
Everything below is decided; anything missing: stop and report.
**POST-AD:** code on `wip/CM2-SEASON2`; no merge to `main` before Thu 2026-12-10 09:00 CET (merge step 4).

## Goal
The server picks the market season by the calendar (Winter from 2026-12-26 00:00 UTC, only when ready); every place that shows a tree species shows the season's good (name, model path, icon, wording). Money, stock, save and remotes do not change.

## Source of truth
`docs/plans/CM2-SEASON2.md` S1-S3, S5-S8, S12, "The 16 goods", Files row a, Final Accept a; DECISION_LOG 2026-12-05 "CM2-SEASON2-D rulings".
Deviations (technical): no `Localization.setSeason` and no `main.client` change (`MarketSeason.current()` reads the attribute itself, no script-order race); a live flip re-renders displays, bays and labels; the map sign follows at the next server start.

## Implementer tier
Tier: L. Reason: lookup on the stock, sale and world paths (inventory, money) plus a server-wide live flip.

## Skill checks
- roblox-data: no saved field; `BusinessState.SCHEMA_VERSION` stays 33 (the chain's, CM2-REBIRTH; Amendment 2); the season is never saved.
- roblox-networking / security: no new remote or action; season = server-set `ReplicatedStorage` attribute; the force hook only in `StudioTestService`.
- roblox-luau-patterns: new logic in new pure modules; shared files get appended blocks or call-site swaps; `Localization.get` never yields.
- roblox-localization: text only through keys; every new key also in `de` (parity test).
- roblox-game-design: wholesale, retail, sizes, rarity, unlocks, quests identical in both seasons; module state reset after each test.

## Files
| File | New/Change |
|---|---|
| `src/shared/MarketSeason.lua`, `MarketGoods.lua`, `LocalizationWinter.lua` | New |
| `src/shared/GameConfig.lua`, `Localization.lua` | appended block |
| `src/shared/NetLook.lua` | 3 guards |
| `src/shared/LotStatsView.lua`, `PricingView.lua` | swaps |
| `src/server/Services/WorldService.lua` | swaps |
| `src/server/main.server.lua` | 2 blocks, 1 context line |
| `src/server/Services/StudioTestService.lua` | 1 command |
| `src/client/WorldLabels.client.lua` | swaps + appended block |
| `src/client/StockingMode.client.lua`, `LotManagerTabs/SupplierTab.lua`, `LotManagerTabs/PricingTab.lua` | swaps |
| `tests/studio/Cases/MarketSeason_Test.lua`, `MarketGoods_Test.lua`, `LocalizationWinter_Test.lua`, `tests/studio/Playtest/Steps/Season.lua` | New |
| `tests/studio/Playtest/RunPlaytest.lua` | `"Season", -- CM2-SEASON2-a` after `"WelcomeGift",` |
| `tests/headless/run.luau` | 3 `sourcePaths` lines |

**Shared with the wip chain** (GAMEPAD, DECORECON-b, G9d-b, 32/33b): -a touches GameConfig, Localization, WorldService, StudioTestService, StockingMode, main.server, RunPlaytest, `run.luau`; UiTheme and UiController are left to SEASON2-c. After each chain merge rebase `wip/CM2-SEASON2` onto `main`: chain side wins, SEASON2 hunk re-applied; new chain en keys with "tree"/"Christmas" get overrides by the Step 3 rule (the string test fails until they do).

## Data and config
Appended before `return GameConfig`:
```lua
-- CM2-SEASON2-a (docs/plans/CM2-SEASON2.md S1, S2, S5): market season by server time.
GameConfig.MarketSeason = {
	Default = "Christmas",
	RefreshSeconds = 5,
	WinterEnabled = false, -- SEASON2-c sets true once all 16 Goods models are uploaded (S2)
	Windows = { { id = "Christmas", startsAt = 0 }, { id = "Winter", startsAt = 1798243200 } }, -- 2026-12-26 00:00 UTC
	GoodsScale = { Small = 0.8, Medium = 1.0, Large = 1.25 },
}
```
`MarketGoods.Goods` (slot → `{ id, snake }`) holds the 16 rows of the design table in `SpeciesOrder` order; `snake` = snake_case of `id` (`FirewoodBundle` → `firewood_bundle`, `SkiSet` → `ski_set`).
Contract for b1/b2 (built there): `ArtAssets/Goods/<GoodId>` Model, pivot at the base centre like `Trees/*`; optional descendants named `WrapOverlay` (a MeshPart from the pipeline, or a container) whose BaseParts ship hidden (Normalize does it), optional number attribute `WrapTransparency` (shown value, default 0).

## Steps
1. **`MarketSeason.lua`** (requires GameConfig only). `SEASONS = { "Christmas", "Winter" }`. `normalize(v: unknown): string` (valid season else `Default`). `scheduled(now: unknown): string`: non-number, NaN or `math.abs(now) == math.huge` → `Default`; else the last window with `startsAt <= now`, none → `Default`. `active(now: unknown, ready: boolean, force: unknown): string`: valid `force` wins; `s = scheduled(now)`; `s == "Winter" and not ready` → `"Christmas"`; else `s`. `setCurrent(season: unknown)`: valid → override, else clears it. `current(): string`: the override; else, when `game:GetService("ReplicatedStorage").GetAttribute` is a function (not in the headless runner), the normalized attribute `MarketSeason`, cached via one lazy `GetAttributeChangedSignal` connection; else `Default`.
2. **`MarketGoods.lua`** (requires GameConfig, TreeArt, MarketSeason, Localization, UiTheme). Every `season` argument is optional, default `MarketSeason.current()`.
   - `goodId(speciesId, season?): string?`: `Goods[speciesId].id` in Winter, else nil (non-slots like `FrostcrownFir` always nil).
   - `name(speciesId, season?)`: good → `Localization.get(Localization.LaunchLanguage, "goodName" .. id)`; else `GameConfig.Trees[speciesId].displayName`, else `tostring(speciesId)`.
   - `shortName(...)`: good → key `"goodShort" .. id` if `Localization.Strings.en` has it, else `name`; else `GameConfig.speciesShortName(speciesId)`.
   - `artPath(speciesId, sizeId, season?)`: good → `"Goods/" .. id`, else `TreeArt.path`.
   - `choose(root, find, role, speciesId, sizeId, season?): TreeArt.Choice`: not a good → `TreeArt.choose(...)`; good → same shape, `path = "Goods/" .. id`, `mode` Art when `find` returns a template, else Primitive with the returned code or `"MissingArtAsset"`, `primitiveScale = TreeArt.primitiveScale(role, sizeId)`.
   - `isGoodPath(path: unknown): boolean` (string starting `"Goods/"`); `isGoodModel(model)` (its `TreeArtPath` attribute).
   - `artScale(role, sizeId, artHeight, path)`: good path and role Display or Pickup → `GoodsScale[TreeArt.sizeOf(sizeId)]`; else `TreeArt.artScale(role, sizeId, artHeight)`.
   - `icon(speciesId, season?)`: good → `"gift"` (c wires `art_good_<snake>`); else `UiTheme.SpeciesIcons[speciesId] or "tree"`.
   - `firstMissing(root, find): string?`: first `"Goods/<id>"` in `SpeciesOrder` order that `find` does not return; nil when all exist.
   - Only if `TreeArt.ghostTemplate` is in the base (CM2-PLACEGHOST; today only on `wip/CM2-PLACEGHOST`): `ghostTemplate(root, find, speciesId, sizeId, partCount)`: not a good → `TreeArt.ghostTemplate(...)`; good → the `Goods/<id>` template when `1 <= partCount(t) <= TreeArt.GHOST_MAX_PARTS`, else nil; native size. Swap the `StockingMode` call to it. Else this is done at the rebase onto a `main` with PLACEGHOST.
3. **`LocalizationWinter.lua`** (data):
   - `Allowlist = { "shop", "eventTitleAdvent", "eventItem", "eventDesc", "decorName", "advent", "sessionAdvent" }` (key prefixes: a key is allowlisted when it starts with an entry).
   - `NewKeys = { en = {...}, de = {...} }` with identical texts: `goodName<GoodId>` (16 names of the design table); `goodShort` FirewoodBundle "Firewood", KnitMittens "Mittens", WinterJacket "Jacket", SparklerBox "Sparklers", RocketBundle "Rockets", FireworkFountain "Fountain", FireworkBattery "Fireworks XL"; `goodLabel = "%s · %s · $%d"`.
   - `en`: an override for each of the 81 en keys outside the allowlist whose text contains "tree" or "Christmas" (case-insensitive), plus `landNetTitle = "Wrapping Machine"`. Text = base text with, in order, "a tree" → "an item", "Trees" → "Items", "trees" → "items", "Tree" → "Item", "tree" → "item", "Christmas" → "Winter"; except: `supplier`, `tabSupplier` "Winter Supplier"; `promptNet`, `netHint` "Wrap it!"; `tutorialNetHold` "Hold Wrap it!"; `lotSignDefault` "Winter Market"; `lotSignOwnerLot` "%s's Winter Market"; `mapWelcome` "Winter Market Village"; `savePanelTitle` "Your markets"; `savePanelTitleFirst` "Your market"; `lmCatalogTitle` "Your goods"; `reviewGreat` '%s "Perfect find!" #%d'; `reviewGood` '%s "Lovely gift!" #%d'; `reviewNoTree` '%s "Nothing for me!" #%d'; `landUnlockNewSpecies` "%d new goods"; `landUnlockNewSpeciesSoon` "%d new goods (coming soon)"; `staffLotWorkerRole` "Stocks items, wraps them and loads customer cars."; `staffNetterRole` "Wraps sold items.".
   - TUT5/CHECKOUTCARRY keys (`tutorial*`, `checkoutAtCounter`, `promptCarry`, `promptLoad`) switch by this rule; none allowlisted.
4. **`Localization.lua`** block before `return Localization`: require LocalizationWinter, MarketSeason; copy each `NewKeys[language]` key only where `Strings[language][key] == nil`; `local baseGet = Localization.get`; redefine `Localization.get(language, key)`: Winter and (`language == "en"` or `Strings[language] == nil`) and an override exists → override; else `baseGet(language, key)`.
5. **`NetLook.lua`**: local `showWrap(model)` sets every `WrapOverlay` descendant and its BaseParts to its `WrapTransparency` or 0. Guards first in each function for a good model (`MarketGoods.isGoodModel`): `squeeze` → set `NetSqueezed` true, return; `applyNetLook` → set `Netted`, `showWrap` when netted, return; `addNet` → `showWrap`, return.
6. **`WorldService.lua`**: in `buildTree` `TreeArt.choose(` → `MarketGoods.choose(`, `TreeArt.artScale(role, sizeId, size.Y)` → `MarketGoods.artScale(role, sizeId, size.Y, choice.path)`; local `speciesName` body → `return MarketGoods.name(speciesId)`.
7. **`main.server.lua`** (clock `os.time()`, never `businessClock`: `advanceClock` must not flip the season):
   - Block A directly before `WorldService.build()`: locals `marketSeasonForce: string?`, `marketSeasonFlipped: (() -> ())?`, `marketSeasonWarned = false`. `publishMarketSeason(): string`: `missing = MarketGoods.firstMissing(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find)`; `ready = config.MarketSeason.WinterEnabled == true and missing == nil`; not ready, not warned and `MarketSeason.scheduled(os.time()) == "Winter"` → once `warn("[SEASON] WinterNotReady " .. (missing or "WinterEnabled"))`; `season = MarketSeason.active(os.time(), ready, marketSeasonForce)`; `changed` = attribute differs; `MarketSeason.setCurrent(season)`; set attribute `MarketSeason`; changed and handler set → `pcall` it (`warn("[SEASON] flip refresh failed " .. err)`); return season. Called once. `setMarketSeasonForce(force: string?): string` sets the force, returns `publishMarketSeason()`.
   - Block B after the `every(EventConfig.RefreshSeconds, "event", …)` block: `marketSeasonFlipped` = for each distinct `saveSlots:activeCompanyId(userId)` over `saveSlots:activeUserIds()`: `companies:refreshPlacements(companyId)`, and with `plots:getPlot(companyId)`: `WorldService.syncReceiving(plotId, companies:getReceivingView(companyId))`. Then `every(config.MarketSeason.RefreshSeconds, "market season", …)` calling `publishMarketSeason()`, returning `true, 0, 0`.
   - Studio context: `setMarketSeasonForce = setMarketSeasonForce, -- CM2-SEASON2-a` after `publishEvent = publishEvent,`.
8. **`StudioTestService.lua`**: `commands.marketSeason(arg)` right after `commands.eventNow`: non-table → `failure("BadArgument")`; `arg.clear == true` → force nil; else `arg.force` must be "Christmas" or "Winter", else `BadArgument`; `success({ season = context.setMarketSeasonForce(force) })`.
9. **Swaps** (season by MarketGoods defaults):
   - `WorldLabels`: `speciesName` body → `MarketGoods.name(speciesId)`; the two `treeLabel` uses (DisplayTree label, Checkout prompt) use `localizedFormat("goodLabel", name, size, price)` when `MarketSeason.current() == "Winter"`. Appended block: on `ReplicatedStorage:GetAttributeChangedSignal("MarketSeason")` one pass over `workspace:GetDescendants()`: `localizeLabel` for TextLabels with `LabelKind`, `localizePrompt` for ProximityPrompts with `PromptKind`.
   - `StockingMode`: `speciesName` body → `MarketGoods.shortName(speciesId)`; header icon → `MarketGoods.icon(current.speciesId)`.
   - `SupplierTab`: `speciesName` body → `MarketGoods.name(speciesId)`; row icon → `MarketGoods.icon(row.speciesId)`. `PricingTab`: both `GameConfig.Trees[speciesId].displayName` → `MarketGoods.name(speciesId)`; icon → `MarketGoods.icon(card.speciesId)`.
   - `LotStatsView`: catalog `icon`/`label` and bestseller `label` → `MarketGoods.icon` / `MarketGoods.name`. `PricingView`: `name = MarketGoods.name(entry.speciesId)` (nil guard kept).

## Tests (headless)
Each case resets `MarketSeason.setCurrent(nil)` after every test, also on failure.
- **MarketSeason_Test** (7): `scheduled flips at the Winter switch` (1798243199 Christmas, 1798243200 Winter, 0 Christmas, 2^40 Winter); `scheduled falls back on bad times` (NaN, ±math.huge, "x", nil → Christmas); `active waits for readiness` ((1798243200,false) Christmas, (1798243200,true) Winter, (0,true) Christmas); `force wins over calendar and readiness` ((0,false,"Winter") Winter, (1798243200,true,"Christmas") Christmas, "Spring" ignored); `config ships Winter off` (WinterEnabled false, Windows[2] Winter 1798243200, RefreshSeconds 5, GoodsScale 0.8/1.0/1.25); `current follows setCurrent` (Winter; nil → Christmas; "Bad" → Christmas); `schema stays 33`.
- **MarketGoods_Test** (9): `every slot has a distinct good` (keys == SpeciesOrder set, 16 distinct ids, `ArtLibrary.isValidPath("Goods/"..id)`, snake rule); `Winter keeps the catalog` (deep snapshot of `GameConfig.Trees` and `SpeciesOrder` equal after calling every function in Winter; `unlockedSpecies(1..4)` equal in both seasons); `Winter names, short names and paths` (DouglasFir "Firewood Bundle", short GiantNobleFir "Fireworks XL", short FrasierFir "Wool Scarf", DouglasFir Large "Goods/FirewoodBundle", icon "gift", each goodName key in en and de); `Christmas equals today` (all slots and sizes: path, name, short name, icon as today); `special trees stay trees` (FrostcrownFir Winter: goodId nil, path = `TreeArt.path`); `choose and artScale for goods` (fake find: Art / Primitive "MissingArtAsset"; Display 0.8/1.0/1.25; Carried = `TreeArt.artScale`); `default season follows current`; `firstMissing names the first gap` (all → nil; SnowBoots absent → "Goods/SnowBoots"; none → "Goods/FirewoodBundle"); `isGoodPath`.
- **LocalizationWinter_Test** (5): `no tree or Christmas text in Winter` (every non-allowlisted en key via `get`); `overrides keep format specifiers` (key exists in en; `%%[%-%d%.]*[%a%%]` sequence equal); `fixed winter texts` (supplier, promptNet, landNetTitle, lotSignDefault, mapWelcome, goodLabel); `Christmas and German unchanged` (Christmas `get("en","supplier")` "Tree Supplier"; Winter `get("de","supplier")` = de text); `overrides are whole texts` (non-empty, no edge spaces, words ≤ base words + 1).

## Playtest (Studio, via playtester)
Smoke plus **109 SEASON_FLIP** (needs 03; in full mode too), helpers as `Steps/Storm.lua` plus `ctx.plotFolder`:
1. (a) `marketSeason{clear=true}`; place one Medium Douglas Fir, `visit` → cash delta C, row salePrice S_c.
2. (b) `marketSeason{force="Winter"}` → `data.season == "Winter"`; poll ≤ 5 s attribute `MarketSeason == "Winter"`; order, receive and place 2 Medium Douglas Firs; every `DisplayedTree_*` with SpeciesId DouglasFir has `TreeArtPath == "Goods/FirewoodBundle"`; its DisplayTree TextLabel contains "Firewood Bundle".
3. (c) `visit` → delta W, salePrice S_w: `S_w == S_c`, `W == C`.
4. (d) `marketSeason{clear=true}` → attribute Christmas ≤ 5 s; the remaining display has `TreeArtPath == "Trees/DouglasFir/Medium"`. (d) also runs after a failure (`pcall` like Storm (d)); the step's own error wins.

## Acceptance
- `lune run tools/check.luau` green; headless **1591/1591** (1570 + 21).
- Final Accept a (1)-(5) of the design; `src/shared/Protocol.lua` and the remote setup unchanged; `SaveMigration_Test` untouched.
- With `WinterEnabled = false` and the real clock nothing visible changes before 2026-12-26 (only attribute `MarketSeason = "Christmas"`).

## Out of scope
b1, b2, c work; UiTheme, UiController; German winter texts. PROVISIONAL: open panels refresh on next open; pickup or carried items built before a flip keep their look until rebuilt.

## Amendment 1 (2026-12-05, planner; ratified and corrected by planner-high): WrapOverlay is a MeshPart
**Cause (verified):** `tools/art/kit/cm2_kit.py` `run(merge="key")` joins all shapes of one palette key into one mesh named after the first part in that key; `Normalize.normalize` keeps only MeshParts and parents each directly to the model. So a good's overlay (part `WrapOverlay`, key `WrapRibbon`, reserved, b1/b2) arrives as one MeshPart `WrapOverlay` with no descendants: Normalize ships it visible and `showWrap` (`FindFirstChild` + `GetDescendants`) shows nothing. Two keys would give two MeshParts named `WrapOverlay`.
**Tier S** (`implementer`): tooling and client look only. Own commit on `wip/CM2-SEASON2`, before the owner's goods build/upload (PC-51 draft), because `art.luau build` runs Normalize. Stage only the three files below plus this plan; `src/shared/ArtPalette.lua` (uncommitted `WrapRibbon`) belongs to b1a.

| # | File | Change |
|---|---|---|
| 1 | `tools/art/lib/Normalize.luau`, step 6 matched-part loop | after `part.CanCollide = not hasColliders`, before `part.Parent = model`: `if pair.partName == "WrapOverlay" then` set `part.Transparency = 1`, `part.CastShadow = false`, `part.CanCollide = false`, `part.CanQuery = false`, `part.CanTouch = false` `end`. Exact name match only. |
| 2 | `src/shared/NetLook.lua` `showWrap` | loop `model:GetDescendants()`; for every instance named exactly `WrapOverlay`: apply the shown value to it when it `IsA("BasePart")`, and to each BasePart in its `GetDescendants()`. Shown value unchanged: number attribute `WrapTransparency` on that part, else 0. |
| 3 | `tests/tools/art_pipeline.luau` | new test after N11: `test("N12 a WrapOverlay part ships hidden", ...)`: `report = probeReport()`, set `report.objects[2].name = "WrapOverlay__RoofRed"` (RoofRed: not the uncommitted key), `model = normalized(report, probeSpec(), makeRaw(report))`; on `partOf(model, "WrapOverlay")` assert `Transparency 1`, `CastShadow false`, `CanCollide false`, `CanQuery false`, `CanTouch false`, `ClassName "MeshPart"`; on `Body` and `Top` assert `Transparency 0`, `CastShadow true`. |
| 4 | Contract line above (line "Contract for b1/b2") | "descendants named `WrapOverlay` (a MeshPart from the pipeline, or a container) whose BaseParts ship hidden (Normalize does it)"; step 5: "every `WrapOverlay` descendant and its BaseParts". |

**Safety:** no report or model in `assets/art/` names a part `WrapOverlay` (grep), so rebuilds of existing assets are unchanged; uploaded `.rbxm` files are untouched.
**Accept:** `lune run tests/tools/art_pipeline.luau` 23/23 (22 + N12); `lune run tools/check.luau` green; headless count unchanged (1591; no headless NetLook case). Studio: b1's queued look check (no ribbon until wrapped, ribbon after wrapping).

## Amendment 2 (2026-12-05, planner-high): chain merge onto CM2-REBIRTH (33)
**Merge facts:** schema 33 (REBIRTH's, no SEASON2 bump); SEASON_FLIP is step **109** (c: 108); pictures Batches **18-20**. Accepted as merged: step 2's deferred `MarketGoods.ghostTemplate` with the `StockingMode` swap (+1 test); `supplierSpecialLocked` Winter text "Buy this item in the Shop first."; `MarketGoods_Test` counts only non-special catalog entries (the Robux specials are not slots, S3).
**Rulings:** (Q1) the good's ghost uses the placed good's scale (`GoodsScale` 0.8/1.0/1.25), so ghost and placed good match. (Gap) fix now: pool keyed by season, an open panel shows the new ghost on the next pointer move; header name and icon still refresh on reopen (PROVISIONAL).
**Tier S** (`implementer`), on top of the staged merge, in the merge commit or one commit right after it:

| # | File | Change |
|---|---|---|
| 1 | `src/shared/MarketGoods.lua`, after `ghostTemplate` | `function MarketGoods.ghostScale(speciesId: unknown, sizeId: unknown, artHeight: number, season: string?): number`: `MarketGoods.goodId(speciesId, season) ~= nil` → `GameConfig.MarketSeason.GoodsScale[TreeArt.sizeOf(sizeId)]`; else `TreeArt.ghostScale(sizeId, artHeight)`. `ghostTemplate` comment: "scaled by `ghostScale`". |
| 2 | `src/client/StockingMode.client.lua` `treeGhost` | replace the `local scale = if ... then 1 else TreeArt.ghostScale(...)` line and its comment with `local scale = MarketGoods.ghostScale(current.speciesId, sizeId, extents.Y) -- CM2-SEASON2-a: as placed`. |
| 3 | same file | require `MarketSeason` (`Shared:WaitForChild("MarketSeason")`, tag `-- CM2-SEASON2-a`). Local `poolKey(sizeId: string): string` returns `MarketSeason.current() .. "/" .. sizeId`. `treeGhost`: `local key = poolKey(sizeId)` and use `key` for `current.templates[...]` and `current.treePool[...]` (size stays `sizeId` for `ghostTemplate` and `ghostScale`). `showSlot`: `local key = poolKey(sizeId)`; the hide loop compares the pool key with `key`. `studioState`: `sizePool = current.treePool[poolKey(current.sizeId)]`. `hideSlot`/`exit` walk every pool: unchanged. |
| 4 | `tests/studio/Cases/MarketGoods_Test.lua` | new test `ghostScale matches the placed good`: `setCurrent("Winter")`: DouglasFir Small/Medium/Large with height 10 → `GoodsScale.Small/Medium/Large`; FrostcrownFir Medium 10 → `TreeArt.ghostScale("Medium", 10)`; `setCurrent("Christmas")`: DouglasFir Medium 10 → `TreeArt.ghostScale("Medium", 10)`. |

**Accept:** `lune run tools/check.luau` green, headless **1808** (1807 + 1); no other count change.
**Studio (playtester, chain's final gate):** (1) step **109 SEASON_FLIP** (`only`); (2) smoke; (3) the full run (all steps, REBIRTH 106 included), since this is the chain's last merge. Manual add-on in the 109 session, forced Winter: open placement for a Medium Douglas Fir, the ghost is the Firewood Bundle, as tall as a placed one (bounding box Y within 0.1 stud); with the panel open run `marketSeason{clear=true}`, move the pointer: the ghost is a tree within 5 s; close: `studioState().leftovers == 0`.
