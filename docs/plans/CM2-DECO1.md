# CM2-DECO1 — Cash decor shop and purchase (9 new items)

Written by `planner-high` (Opus 5.5), 2026-12-02. Everything below is decided; if something is missing, the implementer stops and reports.

## Goal
A save member buys one of the 9 new decorations for cash at the lot computer ("Decor" tile); it lands in the save's decor crate (`decorInventory`). An item is only on sale once its model has landed and placement (DECO3) exists.

## Source of truth
- PRODUCT_SPEC "20 decorations"; DECISION_LOG 2026-11-30 "20 decorations…" ruling (1) + item/price list (PROVISIONAL); DECISION_LOG 2026-12-02 planner (b) model gate; backlog Accept (a)-(d) (`docs/BACKLOG_LATER.md` line 9). No owner decision open.
- Rulings (DECISION_LOG, step 12): **R1** model gate = config switch `DecorShop.Enabled` AND the art model `Decor/<id>` present in `ReplicatedStorage.ArtAssets`; **R2** `Enabled = false` ships with DECO1; CM2-DECO3 sets it `true` in its own diff (nothing is sold before it can be placed); **R3** a not-on-sale id is refused as `UnknownItem` (client never sees it); **R4** art path `Decor/<id>` and the footprint envelope below are binding for DECO2a-c and DECO3; **R5** picture = a ViewportFrame of the landed model (no new icon art); **R6** Studio-only override `decorGate` (release build has no StudioTestService).

## Implementer tier
Tier: L. Reason: money debit, inventory grant, new remote action with validation and rate limits.

## Skill checks
- security: price, on-sale state, cap only from server config/art; payload exactly `{ itemId }`; all checks before the first change; members only (`Forbidden`).
- networking: envelope `{ok, errorCode, revision, data}`; idempotent by `requestId` (`DuplicateRequest`); limiter 10/10 s per action + 40/10 s global (as `Event.Buy`).
- gui: phone first (844x390); `UIGridLayout`, no overlap; the greyed button is not an authority boundary.
- gui/ui_scan: no literal `Color3`, font or `TextSize` in `src/client`; input via `UiKit.onActivated`; modal `"Decor"` claimed/released on every open/close.
- localization: keys en + de, labels ≤ 3 words. luau: `--!strict`, mixin as `CompanyEvents`.

## Shared files with NET1 / ONB4 / ONB5 / ONB7 (all land first)
Add DECO1 lines as separate blocks next to theirs, never edit their lines: `GameConfig.lua` (new table after `GameConfig.Advent`), `Protocol.lua` (action after ONB4's `GoalClaim`), `CompanyStateService.lua` (MEMBER_ACTIONS, `_dispatch`, summary: one line each after ONB4's/ONB7's), `UiTheme.lua` (new table; ONB4 adds `GoalBar`), `UiKit.lua` (MODAL_RAIL only; ONB5 step 7 elsewhere), `UiController.client.lua` (3 lines; ONB4 goal card elsewhere), `Localization.lua`, `tests/headless/run.luau`, `UiTheme_Test`, `UiAssets_Test`, `docs/{GAME_DESIGN,TEST_PLAN,DECISION_LOG}.md`. Playtest step IDs: NET1 88/89, ONB4 90, ONB7 63b → DECO1 takes **91**.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua`, `AdventCalendar.lua`, `Protocol.lua` | Change | steps 1, 3, 4 |
| `src/shared/DecorShop.lua` | New | catalog lookup and gate (pure) |
| `src/server/Services/CompanyDecor.lua` | New | `buy`, `view` + mixin: gate, summary, test override |
| `src/server/Services/{CompanyStateService,StudioTestService}.lua` | Change | steps 6, 7 |
| `src/shared/{UiTheme,Localization}.lua` | Change | steps 8, 9 |
| `src/client/DecorShopPanel.lua` | New | ModuleScript: tile + grid panel |
| `src/client/{UiKit.lua,UiController.client.lua}` | Change | step 11 |
| `tests/headless/run.luau` | Change | `DecorShop`, `CompanyDecor` source paths |
| `tests/studio/Cases/{DecorShop,CompanyDecor}_Test.lua` | New | tests |
| `tests/studio/Cases/UiTheme_Test.lua`, `UiAssets_Test.lua` | Change | tests; ArtIcons count 54 → 55 |
| `tests/studio/Playtest/Steps/Decor.lua`, `RunPlaytest.lua` | New/Change | step 91; install `"Decor"` right after `"Events"` |
| `docs/{GAME_DESIGN,TEST_PLAN,DECISION_LOG}.md` | Change | step 12 |

## Data and config
`GameConfig.DecorShop` (prices PROVISIONAL, DECISION_LOG 2026-11-30; footprint/height PROVISIONAL art envelope in studs, R4):
```lua
GameConfig.DecorShop = {
	Enabled = false, -- R2: CM2-DECO3 sets true
	ArtFolder = "Decor",
	Items = {
		{ id = "MarketGiftPile", price = 250, sizeX = 4, sizeZ = 4, height = 3 },
		{ id = "MarketSnowyBench", price = 400, sizeX = 6, sizeZ = 3, height = 4 },
		{ id = "MarketFirewoodStack", price = 600, sizeX = 5, sizeZ = 3, height = 4 },
		{ id = "MarketSkateSign", price = 900, sizeX = 3, sizeZ = 2, height = 8 },
		{ id = "MarketSantaMailbox", price = 1400, sizeX = 3, sizeZ = 3, height = 6 },
		{ id = "MarketLanternRow", price = 2000, sizeX = 10, sizeZ = 2, height = 7 },
		{ id = "MarketLightArch", price = 3000, sizeX = 10, sizeZ = 3, height = 12 },
		{ id = "MarketCarouselHorse", price = 4500, sizeX = 4, sizeZ = 6, height = 8 },
		{ id = "MarketChristmasPyramid", price = 7500, sizeX = 6, sizeZ = 6, height = 12 },
	},
}
```
Derived (not stored): name key `"decorName" .. id`, art path `ArtFolder .. "/" .. id`. Cap: `GameConfig.Advent.DecorMaxCount` (999). History kind `"DecorPurchase"`. **No schema bump** (confirmed: the crate is an existing map; only its id whitelist grows; an old save has none of the ids and loads unchanged).

## Steps
1. **GameConfig**: add the table above right after `GameConfig.Advent`.
2. **`src/shared/DecorShop.lua`** (`--!strict`; requires only `GameConfig` and `ArtLibrary`; never `BusinessState` or `AdventCalendar`, which would make a require cycle via step 3):
   - `export type Item = { id: string, price: number, sizeX: number, sizeZ: number, height: number }`.
   - `DecorShop.item(id: unknown): Item?` (linear search of `Items`); `DecorShop.isItem(id: unknown): boolean`.
   - `DecorShop.nameKey(id: string): string` = `"decorName" .. id`; `DecorShop.artPath(id: string): string`.
   - `DecorShop.isOnSale(id: unknown, artRoot: Instance?, force: boolean?): boolean`: not an item → false; `force == true` → true; `force == false` → false; else `GameConfig.DecorShop.Enabled == true` and `ArtLibrary.find(artRoot, artPath(id)) ~= nil`.
   - (in `CompanyDecor.lua`, requires `BusinessState`, `DecorShop`, `GameConfig`) `CompanyDecor.buy(state, id: unknown, onSale: boolean): (boolean, any)`, checks in this order, all before any change: not `isItem` or not `onSale` → `false, "UnknownItem"`; `count = state.decorInventory[id] or 0`; `count >= DecorMaxCount` → `"DecorFull"`; `state.cash < price` → `"InsufficientFunds"`. Then `state.cash -= price; state.spent += price; BusinessState.record(state, "DecorPurchase", -price); state.decorInventory[id] = count + 1`; return `true, { itemId = id, price = price, count = count + 1, cash = state.cash }`.
   - `CompanyDecor.view(state, isOnSale: (id: string) -> boolean): { items: { { id: string, price: number, count: number } } }` in config order, on-sale items only.
3. **AdventCalendar** `isDecorItem`: add `or DecorShop.isItem(value)` (require `DecorShop`; it must not require AdventCalendar). Extend the schema comment above `isDecorInventory`: "CM2-DECO1: + GameConfig.DecorShop ids, no bump".
4. **Protocol**: `Protocol.Actions.DecorBuy = "Decor.Buy"` (comment `-- CM2-DECO1: buy a cash decoration (companies:handle)`), add to `actionSet`. Validate branch: `hasOnlyKeys(payload, { itemId = true })` else `"UnexpectedField"`; `not ShopConfig.isKey(payload.itemId)` → `"UnknownItem"`.
5. **`src/server/Services/CompanyDecor.lua`** mixin (as `CompanyEvents`), `CompanyDecor.install(CompanyStateService)` adds:
   - `local function artRoot(): Instance?` → `nil` when `typeof(ReplicatedStorage) ~= "Instance"` (headless fake), else `ArtLibrary.root(ReplicatedStorage)`.
   - `CompanyStateService:decorOnSale(id: string): boolean` = `DecorShop.isOnSale(id, artRoot(), self._decorGateOverride)`.
   - `CompanyStateService:_buyDecor(state, payload)` = `CompanyDecor.buy(state, payload.itemId, DecorShop.isItem(payload.itemId) and self:decorOnSale(payload.itemId))`.
   - `CompanyStateService:decorShopView(state)` = `CompanyDecor.view(state, function(id) return self:decorOnSale(id) end)`.
   - `CompanyStateService:setDecorGateForTest(open: boolean?)` sets `self._decorGateOverride` (nil = config + art). Comment: Studio test instrument only.
6. **CompanyStateService**: require and `CompanyDecor.install(CompanyStateService)` next to `CompanyEvents.install`; `MEMBER_ACTIONS[Protocol.Actions.DecorBuy] = true`; `_dispatch` branch `elseif action == Protocol.Actions.DecorBuy then succeeded, result = self:_buyDecor(state, payload)` after the `EventBuy` branch; GetSummary data line `decorShop = self:decorShopView(state), -- CM2-DECO1` after `event`. Revision, dirty, request record and limits stay on the generic path.
7. **StudioTestService** `commands.decorGate(arg)`: table with `open == true`, `open == false` or `clear == true`, else `failure("BadArgument")`; calls `companies:setDecorGateForTest(if arg.clear == true then nil else arg.open)`; `success(true)`.
8. **UiTheme**: `UiTheme.ComputerPage.DecorButton = "Main"`; `UiTheme.ArtIcons.decorshop = "art_icon_decor_shop"` (exists in UiAssets, 64x64, untinted); `UiTheme.IconFallback.decorshop = "decor"`; `UiTheme.DecorShopGrid = { cell = 168, compactCell = 120, gap = 10, pictureShare = 0.5, maxCols = 3 }` (PROVISIONAL); `function UiTheme.decorShopColumns(width: number, compact: boolean): number` = `math.clamp(math.floor((width + gap) / (cell + gap)), 1, maxCols)` with the compact cell when compact.
9. **Localization** en / de: `decorButton` "Decor" / "Deko"; `decorShopTitle` "Decor shop" / "Deko-Laden"; `decorOwned` "Own: %d" / "Hast: %d"; `decorBought` "In your crate!" / "In der Kiste!"; `decorErrorFull` "Crate is full" / "Kiste ist voll"; names en / de: GiftPile "Gift Pile" / "Geschenkeberg", SnowyBench "Snowy Bench" / "Schneebank", FirewoodStack "Firewood Stack" / "Holzstapel", SkateSign "Ice-Skate Sign" / "Schlittschuh-Schild", SantaMailbox "Santa Mailbox" / "Weihnachtsbriefkasten", LanternRow "Lantern Row" / "Laternenreihe", LightArch "String-Light Arch" / "Lichterbogen", CarouselHorse "Carousel Horse" / "Karussellpferd", ChristmasPyramid "Christmas Pyramid" / "Weihnachtspyramide" (keys `decorNameMarket…`). Reuse `shopBuy`, `insufficientFunds`, `shopErrorBusy`, `rewardErrorFailed`, `closeGlyph`.
10. **`src/client/DecorShopPanel.lua`** (ModuleScript, `new(context: LotManager.TabContext): { render: (summary: any?) -> () }`), built like `EventShopPanel` (`screenGui("DecorUI", 15)`, window, header icon `"decorshop"`, close and layout as there):
    - Tile: `UiKit.addRailButton("DecorButton", "decorButton", 15, "decorshop")`; `Visible = CompanyReady and #items > 0` (items from the last `summary.decorShop.items`); hidden → close the panel.
    - Grid: `ScrollingFrame` "Grid" + `UIGridLayout` (cell `UiTheme.DecorShopGrid` cell x (cell + 64) px, gap; columns from `decorShopColumns` in `UiKit.onLayout`). Cell `Item_<id>` (`UiKit.card`): `Picture` ViewportFrame (top `pictureShare` of the cell), `Name` label (`decorName<id>`), `Price` label (`UiTheme.formatMoney(price)`), `Owned` label (`decorOwned`, count), `BuyButton` (`shopBuy`, Primary; `UiKit.setEnabled(button, false, …)` and `Active = false` when `summary.cash < price` or in flight). No other text.
    - Picture: `ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), DecorShop.artPath(id))`; found → `ArtLibrary.prepareClone`, parent to a `WorldModel` in the ViewportFrame, `Camera` FieldOfView 40 at `CFrame.lookAt(center + Vector3.new(1, 0.7, 1).Unit * (maxSize * 1.6), center)` from `model:GetBoundingBox()`; not found (Studio override only) → `UiKit.setIcon(label, "decorshop", "top")` on an empty `Picture` label.
    - Buy: `context.request("Decor.Buy", { itemId = id })`; ok → status `decorBought`; error map `InsufficientFunds → insufficientFunds`, `DecorFull → decorErrorFull`, `RateLimited`/`DuplicateRequest → shopErrorBusy`, else `rewardErrorFailed`; then `context.refresh()`. Modal id `"Decor"` claim/release as EventShopPanel.
11. **UiKit**: `MODAL_RAIL.Decor = "DecorButton"`. **UiController**: require `DecorShopPanel`; `local decorPanel = DecorShopPanel.new(context)` after `eventPanel`; `decorPanel.render(response.data)` / `decorPanel.render(nil)` after each `eventPanel.render`.
12. **Docs**, one line each: GAME_DESIGN (shop, gate R1/R2), TEST_PLAN step 91, DECISION_LOG "CM2-DECO1 rulings R1-R6".

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| DecorShop_Test | catalog matches the decision | 9 ids, prices, order as Data; `artPath` `Decor/<id>`; sizes > 0; no id in `Advent.DecorItems`, EventConfig decor or `ShopConfig`; every `decorName<id>` in en and de |
| DecorShop_Test | gate needs switch and model | fake art root (nodes as ArtLibrary_Test): Enabled false + model → false; Enabled true + model → true; true + no model → false; force true → true; force false + model → false; unknown id → false (restore Enabled after) |
| CompanyDecor_Test | buy debits once and fills the crate | cash 1000, GiftPile: cash 750, spent +250, last history `DecorPurchase` -250, crate 1, result shape |
| CompanyDecor_Test | buy refuses without a change | cash 249 → `InsufficientFunds`; crate 999 → `DecorFull`; onSale false → `UnknownItem`; cash, crate, history unchanged each |
| CompanyDecor_Test | view lists on-sale items in order | predicate on 2 ids → 2 rows in config order with counts |
| DecorShop_Test | crate takes shop ids, old save unchanged | `isDecorInventory` true with 9 ids, false with `"Nope"`; a fresh state round-trips through `BusinessState.migrate` equal; schema version unchanged |
| CompanyDecor_Test | buys through handle when open | `setDecorGateForTest(true)`, cash 10000, Pyramid: ok, cash 2500, crate 1, revision +1 |
| CompanyDecor_Test | replay is not a second debit | same `requestId` → `DuplicateRequest`, cash and crate once |
| CompanyDecor_Test | closed gate sells nothing | default (headless: no art) → `UnknownItem`, cash same; summary `decorShop.items` empty |
| CompanyDecor_Test | payload is exact | extra `price` → `UnexpectedField`; `itemId = 5` → `UnknownItem`; cash same |
| CompanyDecor_Test | members only and rate limited | member 77 ok; 99 `Forbidden`; 11th request in 10 s `RateLimited` |
| CompanyDecor_Test | summary rows when open | 9 rows, prices, counts after one buy |
| CompanyDecor_Test | reload keeps the purchase | fakePersistence save, reload: cash and crate equal |
| CompanyDecor_Test | test override clears | `setDecorGateForTest(nil)` → closed again |
| UiTheme_Test | decor shop tile and grid | `ComputerPage.DecorButton == "Main"`; `ArtIcons.decorshop` piece exists; columns 1..3 at 844 compact and 1920 |

## Playtest (Studio, via playtester)
Studio **now** (money, inventory, purchases). Smoke run + step 91 + UI reading.
1. Step `91 DECOR_SHOP` (deps `{ "03" }`, `Steps/Decor.lua`): (a) customers paused; `decorGate {clear=true}`: summary `decorShop.items` empty, `Decor.Buy MarketGiftPile` → `UnknownItem`, cash same. (b) `decorGate {open=true}`: 9 rows in config order. (c) `setProgression cash 249` → GiftPile `InsufficientFunds`, cash 249. (d) cash 10000: GiftPile ok (cash 9750, crate +1); same requestId → `DuplicateRequest`; Pyramid ok (cash 2250, crate +1). (e) extra `price` → `UnexpectedField`. (f) `flush`, `rejoin`: cash 2250 and both crate counts kept. Always `decorGate {clear=true}` at the end.
2. UI (`decorGate open`): tray shows Lot Manager, Decor, Settings; `press DecorButton` → 9 cells, unaffordable Buy greyed; a buy raises the count. Probe 0 at 1920x1080 and 844x390, screenshots. Gate cleared → tile hidden.

## Acceptance
- `lune run tools/check.luau` PASS; tests = count after ONB7 lands **+15 passed / +15 run**; `lune run tests/tools/ui_scan.luau` 0 hits.
- Backlog (a)-(d) met with R1-R6; Studio smoke + step 91 PASS, UI probe 0 both sizes.
- Release: `Enabled = false` or no `Decor/<id>` model → tile hidden, `Decor.Buy` refuses.

## Out of scope
Placement, schema 27, flipping `Enabled` (DECO3); models (DECO2a-c); COCOA1; Robux decor; balance (CM2-28).

## Amendment 1 (2026-12-03, implementer questions after the headless pass)
1. **Dialog spec.** In `UiTheme.Dialogs`, right after `Event`, add a `-- CM2-DECO1` entry. It has only a title above the grid, so the HUD is hidden while it is held (`hudHiddenBy` checks `Dialogs[held]`) and there is no countdown or hint gap:
   `Decor = { plaque = true, listTop = 40, footerHeight = 52, minList = 120, maxWidth = 560, maxHeight = 600, widthScale = 0.94, heightScale = 0.86 },` (PROVISIONAL). The frame is the same as Event's, and 560 fits 3 cells of 168 + 2 gaps + padding. `DecorShopPanel` uses `UiTheme.Dialogs.Decor`; the modal id stays `"Decor"`. In `UiTheme_Test` the phone-baseline test loops over all `Dialogs` and needs a `BASELINE` entry per name: add `Decor = <the same {w, h} as that row's Event>` to every `BASELINE` row (`-- CM2-DECO1`). This is an existing test, so no new test.
2. **Price text.** The `Price` label shows `localizedFormat("eventPriceCash", UiTheme.formatMoney(price))` ("$250" / "250 $"). No new key.
3. **Confirmed.** (a) The `DecorButton = "Main"` line in the existing `UiTheme_Test` "puts the computer buttons on their pages" is part of this task. (b) The StyLua re-wrap of `AdventCalendar.isDecorItem` (line breaks only) is accepted. Test delta unchanged: +15.
4. **DECISION_LOG entry** (reviewer adds it under today's date): "## 2026-12-03 — planner: CM2-DECO1 cash decor shop rulings. R1 an item is on sale only when `GameConfig.DecorShop.Enabled` is true and its model `ArtAssets/Decor/<id>` exists; R2 `Enabled` ships `false` and CM2-DECO3 sets it `true` (nothing sold before it can be placed); R3 an id not on sale is refused as `UnknownItem`; R4 art path `Decor/<id>` and the per-item footprint/height envelope in `GameConfig.DecorShop` (PROVISIONAL) bind DECO2a-c and DECO3; R5 the shop picture is a ViewportFrame of the landed model (no new icon art); R6 the Studio-only command `decorGate` opens/closes/clears the gate for tests (absent from the release build). No schema bump: shop ids join the `decorInventory` whitelist."
