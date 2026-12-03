# CM2-DECO3 — Place decor from the crate (schema 27)

`planner-high`, 2026-12-03. Runs after CM2-DECO1 lands (`DecorShop`, `CompanyDecor`, `_decorGateOverride`, `decorGate`, step 91). If something is missing, stop and report.

## Goal
A member opens the crate (Decorate tile [B]), taps "Place", turns a green/red ghost in front of the character and places it on the own lot; "Pick up" returns it. Placements persist (schema 27); all 25 ids placeable.

## Source of truth
Backlog (a)-(f) (`docs/BACKLOG_LATER.md` l. 14); DECISION_LOG 2026-11-30 "20 decorations" (`MaxPlaced` 40, yaw 45°), 2026-12-02 planner (b), (d); DECO1 R1-R6; MODEL_INTEGRATION "Decor art"; NET1 `Netting`.
Rulings (DECISION_LOG, step 14): **R1** placeable = footprint known AND (`Decor/<id>` art present or DECO1 override `_decorGateOverride == true`); override `false` blocks; no Part placeholder live. **R2** footprint = axis-aligned box of the envelope turned by yaw (odd multiples of 45°: both halves (hx+hz)·√½; 90/270 swap). **R3** NPCs pass through decor (stand's collision group); players collide with `Collider_Body`; the String-Light Arch keeps its solid collider (split later). **R4** placement id `"decor:" .. requestId`. **R5** load-time normalize returns invalid entries to the crate, never deletes an owned item. **R6** `GameConfig.DecorShop.Enabled = true`.

## Implementer tier
Tier: L. Reason: save schema 27 + migration, inventory moves, two new validated remote actions.

## Skill checks
- data: 26→27 tested; no NaN/inf saved; normalize, then strict validate.
- security/networking: values only from server state/config; checks before the first change; members only; exact keys, NaN first; generic limiter; `requestId` idempotent; prompt hiding is cosmetic.
- input/gui: B gated (`gameProcessed`, TextBox, held modal); phone first; ui_scan clean; modals claimed/released.
- localization: en + de, ≤ 3 words. luau: `--!strict`, mixin like `CompanyEvents`.

## Shared files
NET1, ONB4, ONB5, ONB7, DECO1 land first. Add DECO3 lines as separate blocks after theirs; edit no foreign line except `DecorShop.Enabled` (R6) and DECO1 step 91 (step 13). Schema 27 is DECO3's (COCOA1 28).

## Files
New: `src/shared/{DecorFootprint,DecorPlacement}.lua`, `src/server/Services/{CompanyDecorPlace,DecorWorld}.lua`, `src/client/{DecorPicture,DecorCratePanel,DecorPlaceMode}.lua`, `tests/studio/Cases/{DecorPlacement,CompanyDecorPlace}_Test.lua`, `tests/studio/Playtest/Steps/DecorPlace.lua`.
Change: `src/shared/{GameConfig,Stocking,Staff,BusinessState,Protocol,Localization}.lua`; `src/server/Services/{CompanyStateService,StudioTestService,WorldService}.lua`, `src/server/main.server.lua`; `src/client/{UiController.client,WorldLabels.client,StockingMode.client,BreakAreaMode}.lua`; `tests/headless/run.luau` (4 new module paths); `tests/studio/Cases/{SaveMigration,Protocol,GameConfig}_Test.lua`; `Playtest/Steps/Decor.lua` (step 13), `RunPlaytest.lua` (install `"DecorPlace"` after `"Decor"`); `docs/{GAME_DESIGN,TEST_PLAN,DECISION_LOG,TECHNICAL_ARCHITECTURE}.md`.

## Data and config
1. `GameConfig.DecorShop.Enabled = true`. New table after `GameConfig.DecorShop`:
   `GameConfig.DecorPlacement = { MaxPlaced = 40, YawStep = 45, Grid = 0.5, EdgeTolerance = 0.01, GhostDistance = 4, PreviewSeconds = 0.1, Footprints = { … } }` (MaxPlaced, YawStep, GhostDistance PROVISIONAL). `Footprints`: `{ id, sizeX, sizeZ, height }` for the 16 non-shop ids, from the "DECO3 envelopes" lines of MODEL_INTEGRATION DECO4a, 4b, 4c in that order; Market ids use `DecorShop.Items`.
   Save field (schema 27): `decorPlacements`: array ≤ MaxPlaced of `{ id: string 1..96, itemId, x, z, yaw }`, lot frame; x/z on Grid, |v| ≤ `Placement.CoordinateLimit`; yaw 0..315 step 45; ids unique.

## Steps
2. **DecorFootprint** (requires only `GameConfig`, `DecorShop`): `size(id: unknown): { sizeX, sizeZ, height }?` (DecorShop.item, then Footprints); `ids(): { string }` (DecorShop order, then Footprints; 25); `box(itemId, x, z, yaw): Box?` per R2; `artPath(id)` = `"Decor/" .. id`.
3. **DecorPlacement** (requires `GameConfig`, `Stocking`, `DecorFootprint`, `ArtLibrary`, `LotArt`; never `BusinessState`):
   - `isEntry(v)`, `isPlacements(v)` (array only, size, unique ids), `copy(list)`, `boxes(list, ignoreId?)`.
   - `check(input: Stocking.LayoutInput, itemId, x, z, yaw): (boolean, string?)` in order: no footprint `UnknownItem`; box outside x ±LotHalfWidth, maxZ > LotHalfDepth, minZ < -(LotHalfDepth + BackDepthPerLevel·level) `OutsideLot`; overlaps a `Placement.KeepClear` box, `Customers.Npc.BrowseNettingZone` or the break-area box `KeepClear`; tree circle reaches it (`Stocking.hitsBox`) or overlaps an `input.decor` box `TooClose`. Overlap: `a.min < b.max - tol and b.min < a.max - tol` on both axes.
   - `isPlaceable(id, artRoot, force?)` per R1.
   - `place(state, payload, placementId, placeable): (boolean, any)`, all before any change: not placeable `UnknownItem`; crate < 1 `NotInCrate`; `#list >= MaxPlaced` `DecorLimit`; `check(Stocking.layoutInput(state), …)` fails `InvalidPlacement`. Then crate −1 (key removed at 0), append; return `{ placementId, itemId, x, z, yaw, count, placed }`.
   - `pickUp(state, placementId)`: missing `UnknownPlacement`; crate ≥ `Advent.DecorMaxCount` `DecorFull`; then remove, crate +1; return `{ placementId, itemId, count, placed }`.
   - `normalize(state): number` (R5): non-table → `{}`; keep an entry if `isEntry`, id unseen, kept < MaxPlaced and `check` passes without trees and decor; else crate +1 when its itemId has a footprint (cap 999). Returns that count.
   - `crateView(state, placeable)`: `{ items = { { id, count } } (ids() order, count ≥ 1, placeable), placed, max }`.
   - `worldYaw(facing, yaw)` = `LotArt.roadYaw(facing) + math.rad(yaw)`.
4. **Stocking**: `LayoutInput.decor: { Box }?`; `layoutInput(state)` fills it from `state.decorPlacements`; `check`: tree circle reaching a decor box → `TooClose` (after the tree loop). **Staff.checkBreakArea**: overlap with `input.decor` → `KeepClear`.
5. **BusinessState**: `SCHEMA_VERSION = 27`; `new()` `decorPlacements = {}`; block `26 → 27`: `decorPlacements = {}`; legacy v1 path too; current-schema branch `DecorPlacement.normalize(state)` after `GoalLadder.normalize`; `validate` checks `DecorPlacement.isPlacements` after decorInventory.
6. **Protocol**: `DecorPlace = "Decor.Place"`, `DecorPickUp = "Decor.PickUp"` (`-- CM2-DECO3 (companies:handle)`), in `actionSet`. Place: exact keys `{itemId, x, z, yaw}` else `UnexpectedField`; no footprint `UnknownItem`; x/z not finite, > CoordinateLimit or off Grid, yaw not integer in [0, 360) step YawStep → `InvalidPlacement`. PickUp: exact `{placementId}` else `UnexpectedField`; not a string 1..96 → `InvalidPlacementId`.
7. **Localization** en / de: `decorateTile` Decorate/Deko; `decorCrateTitle` Decor crate/Deko-Kiste; `decorCrateEmpty` Your crate is empty/Deine Kiste ist leer; `decorCount` x%d; `decorPlacedCount` Placed: %d/%d / Steht: %d/%d; `decorPlace` Place/Aufstellen; `decorTurn` Turn/Drehen; `decorPlaceNow` Place!/Hinstellen!; `decorCancel` Cancel/Abbrechen; `decorGoodSpot` Good spot!/Guter Platz!; `decorBlocked` Something is in the way/Da steht etwas im Weg; `decorNoneLeft` None left/Keine mehr da; `decorLimit` Decor limit reached/Deko-Limit erreicht; `decorPlacedToast` Placed!/Hingestellt!; `decorPickUp` Pick up/Aufheben; `decorBackInCrate` Back in your crate!/Zurück in der Kiste!.
8. **CompanyDecorPlace** mixin: `artRoot()` as DECO1; `:decorPlaceable(id)` = `isPlaceable(id, artRoot(), self._decorGateOverride)`; `:_placeDecor(state, payload, requestId)` = `place(…, "decor:" .. requestId, self:decorPlaceable(payload.itemId))`; `:_pickUpDecor`; `:decorCrateView`; `:setDecorChangedHandler(h)`; `:_notifyDecor(companyId, session)` (pcall + warn as `_notifyBreakArea`, passes a copy). Studio-only: `:setDecorCrateForTest(companyId, itemId, count)` (integer 0..999, 0 removes; revision +1, dirty), `:clearDecorForTest(companyId)` (list `{}`).
9. **CompanyStateService**: require + install after `CompanyDecor`; `MEMBER_ACTIONS` both; `_dispatch` branches after `DecorBuy` (`self:_placeDecor(state, payload, request.requestId)`, `self:_pickUpDecor(state, payload)`); success field `decorChanged` for both; `handle`: notify and clear it next to the break-area lines; GetSummary `decorCrate = self:decorCrateView(state), -- CM2-DECO3` after `decorShop`; `snapshotForTest` adds `decorPlacements` (copy).
10. **StudioTestService**: `decorCrate {itemId, count, userId?}`, `decorClear {userId?}`; failures as `setProgression`.
11. **DecorWorld.sync(plot, placements, ctx: LotArtWorld.Ctx)** rebuilds folder `Decor`, like `NettingWorld.machine`. Per entry: model `Decor_<id>` at `CFrame.new(ctx.lotPosition(plot, x, z, ctx.lotTop(plot))) * CFrame.Angles(0, worldYaw(ctx.facing(plot), yaw), 0)`; `LotArt.choose(artPath)`. Art: `prepareClone`, all parts Anchored, no collide/query/touch except `Collider_Body` (Transparency 1, CanCollide, CanQuery); "Art". No art (override only): `reportMissing`, Part `Collider_Body` (sizeX, height, sizeZ) at height/2, `Color3.fromRGB(176, 58, 46)`, "Primitive". Attributes `PlacementId`, `ItemId`, `LotX`, `LotZ`, `Yaw`; `ctx.setCollisionGroup(model, ctx.group)`. Prompt `DecorPickUp` on the collider: "Pick up", hold 0.3, distance 10, no line of sight, key E; attributes `PromptKind`, `PlacementId`, `ItemId`, `PlotId` = plot.Name. `WorldService.syncDecor(plotId, placements)` (`ART_CTX`); **main.server.lua**: handler → `syncDecor`; `syncPlotWorld` / `clearPlotVisuals` add `syncDecor(plotId, state.decorPlacements)` / `{}`.
12. **Client** (look as DECO1 `DecorShopPanel`):
   - `DecorPicture.fill(parent, id): boolean`: DECO1's ViewportFrame code; false without art.
   - `DecorCratePanel.new(context)` → `{ render(summary?) }`: tile `UiKit.addActionTile("DecorateTile", "decorateTile", 20, "decor", Enum.KeyCode.B)`, visible when CompanyReady and `summary.decorCrate`; `screenGui("DecorCrateUI", 15)`, modal `"DecorCrate"`; grid `UiTheme.DecorShopGrid` + `decorShopColumns`; cell `Crate_<id>`: `Picture`, `Name`, `Count`, `PlaceButton` (Primary; off at `placed >= max`); label `Placed`; empty → label `Empty`. Place → close, `DecorPlaceMode.start(id, context.request, context.refresh)`. B (gated) toggles.
   - `DecorPlaceMode.start(itemId, request, refresh)`: modal `"DecorPlace"`; bar as `BreakAreaMode` (`Header`, `Reason`, `TurnButton` [R], `PlaceButton` [Enter], `CancelButton` [Q]). Ghost under the camera: art clone (Transparency 0.5, no collide/query/touch) + Part `Footprint` (box × 0.2, `UiKit.Colors.Valid`/`Red`). RenderStepped: lot point = root + LookVector·(GhostDistance + half box depth), on Grid; every PreviewSeconds `check` on plot data (DisplayedTrees `LotX/LotZ/SizeId`, `LotExpansionLevel`, `BreakAreaX/Z`, `Decor` children); reason `decorGoodSpot`, `stockOutsideLot`, `stockKeepClear` or `decorBlocked`. Turn: yaw + 45 mod 360. Place (green only): ok → `decorPlacedToast`, exit, refresh; `NotInCrate → decorNoneLeft`, `DecorLimit → decorLimit`, `InvalidPlacement → decorBlocked`, `RateLimited`/`DuplicateRequest → shopErrorBusy`, else `rewardErrorFailed`. Exit on cancel, death, character removal.
   - `DecorPlaceMode.bindPickUp(request, refresh)`: `DecorPickUp` prompts `Enabled` locally only on the player's `PlotId` (on add and change); trigger → `Decor.PickUp`; ok → `decorBackInCrate`, refresh; `DecorFull → decorErrorFull`, else `rewardErrorFailed`.
   - **WorldLabels**: `DecorPickUp` → `decorPickUp`, ObjectText `decorName<ItemId>`. **StockingMode**, **BreakAreaMode**: `LayoutInput.decor` from the plot's `Decor` children. **UiController**: crate panel after DECO1's, render beside it, `bindPickUp` once.
13. **DECO1 fix**: step 91 (a) and its UI "tile hidden" check use `decorGate {open=false}` (with Enabled true and art present, `clear` means open); a test asserting the default `Enabled == false` asserts `true`.
14. **Docs**, one line each: GAME_DESIGN, TEST_PLAN 92/92b, TECHNICAL_ARCHITECTURE §4 (schema 27), DECISION_LOG "CM2-DECO3 R1-R6". After 92b PASS: drop the six DECO2a-4c "Studio-Test ausstehend" lines, tick those rows.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| DecorPlacement_Test | every crate id has a footprint | `ids()` 25 = DecorShop + `Advent.DecorItems` + EventConfig decor ids, both ways; sizes = envelopes |
| DecorPlacement_Test | footprint turns with yaw | GiftPile 0 → 4x4; LanternRow 90 → 2x10; 45 → 6·√½ both |
| DecorPlacement_Test | lot bounds follow the level | GiftPile (0, -30): `OutsideLot` at 0, ok at 1 |
| DecorPlacement_Test | keep-clear at every lot level | levels 0..max: centre of each KeepClear box and BrowseNettingZone `KeepClear`; (-30, 0) ok |
| DecorPlacement_Test | trees, decor, break area block | tree `TooClose`; decor `TooClose`; touching edges ok; break area `KeepClear` |
| DecorPlacement_Test | gate needs a model | no art false; force true true; fake art true; force false false; unknown id false |
| DecorPlacement_Test | place moves one out | count 2 → entry, crate 1; count 1 → key removed; result shape |
| DecorPlacement_Test | place refuses unchanged | `UnknownItem`, `NotInCrate`, `DecorLimit` at 40, `InvalidPlacement`; state equal |
| DecorPlacement_Test | pick up returns it | crate +1, entry gone; `UnknownPlacement`; crate 999 `DecorFull` unchanged |
| DecorPlacement_Test | normalize returns bad entries | bad coords, in Bays, duplicate, 41st → crate +1; bad itemId dropped |
| DecorPlacement_Test | trees and break area avoid decor | `Stocking.check` `TooClose`; `Staff.checkBreakArea` `KeepClear` |
| CompanyDecorPlace_Test | place and pick up via handle | gate open: Place ok, revision +1, handler 1 entry; PickUp ok, handler 0 |
| CompanyDecorPlace_Test | replay is not a second move | same `requestId` `DuplicateRequest`; one move |
| CompanyDecorPlace_Test | payload is exact | extra key; yaw 30, x 0.3, NaN; unknown id; placementId 5 → codes of step 6 |
| CompanyDecorPlace_Test | members only, rate limited | non-member `Forbidden`; 11th Place in 10 s `RateLimited` |
| CompanyDecorPlace_Test | closed gate places nothing | headless default `UnknownItem`; `decorCrate.items` empty |
| CompanyDecorPlace_Test | reload keeps placements | fakePersistence save + reload equal |
| CompanyDecorPlace_Test | crate view | `ids()` order, counts, placed, max 40 |
| SaveMigration_Test | schema 27 adds decor placements | v26 → 27, `{}`, crate unchanged |
| SaveMigration_Test | placements round-trip | 3 entries equal; corrupt entry back in the crate |
| SaveMigration_Test | validate rejects bad placements | 41 entries, NaN, yaw 30, duplicate id → false |
| Protocol_Test | decor actions validate | in `actionSet`; good ok; codes as step 6 |
| GameConfig_Test | decor placement config | 40, 45, 0.5, 16 footprints, `DecorShop.Enabled` true |

## Playtest (Studio, via playtester)
Studio **now** (schema, inventory, world). Smoke + 91 + 92 + 92b + UI. `Steps/DecorPlace.lua`:
1. `92 DECOR_PLACE` (deps `{ "03", "91" }`): customers paused; `decorClear`; crate GiftPile 2, LanternRow 1; free spots by scanning the Grid with `check` on the snapshot. (a) GiftPile ok, crate 1; `Decor_<id>` "Art", collider CanCollide, stand's group, prompt. (b) same requestId `DuplicateRequest`. (c) (35, -10) `InvalidPlacement`. (d) LanternRow yaw 90: model yaw = `worldYaw` ±0.01. (e) PickUp GiftPile: crate 2, model gone. (f) `flush`, `rejoin`: LanternRow back. End: `decorClear`, `decorGate {clear=true}`.
2. `92b DECOR_LOOK` (deps `{ "92" }`): lotExpansion max; all 25 placed yaw 0 in the back area; each "Art", extents ≤ envelope + 0.05, Neon only in `Glow`/`Lights`/`Flames`/`Flame`/`Star`; holds 60 s (ServerStorage `PlaytestDecorLookReady`); picks all up.
3. Playtester (deferred DECO2a-c/4a-c look checks): screenshots of all 25; each reads as its name, grounded, faces the road; arch blocks walking (R3). UI: tile, B, ghost green → red at the bays, Turn, Place!, Pick up. Probe 0 at 1920x1080 and 844x390.

## Acceptance
- `lune run tools/check.luau` PASS; tests = count after DECO1 **+23 passed / +23 run**; ui_scan 0.
- Backlog (a)-(f) with R1-R6; playtest above PASS.

## Out of scope
Move, clear all (CM2-32/33); arch collider split; NPCs avoiding decor; 35c; COCOA1; models.

## Amendment 1 (2026-12-03, planner-high): Studio failures
1. **Unit runner (3 FAIL, Studio only).** Cause: they treat "no override" as closed, but in Studio Enabled is true (R6) and the art exists, so nil means open. Fix:
   - `CompanyDecor_Test` "closed gate sells nothing": `service:setDecorGateForTest(false)` first.
   - `CompanyDecor_Test` "test override clears": after `setDecorGateForTest(nil)` assert `service._decorGateOverride == nil`; then `setDecorGateForTest(false)`: `decorOnSale(GIFT)` falsy, buy → `UnknownItem`, cash 10000.
   - `CompanyDecorPlace_Test` "closed gate places nothing": `service:setDecorGateForTest(false)` first.
2. **Step 92b `FrostCrystalFir place failed: UnknownItem`.** Not the grant (`decorCrate` returned true for all 25; Protocol passes). `UnknownItem` from `DecorPlacement.place` means `isPlaceable` was false: with `decorGate {clear=true}` that means `ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), "Decor/FrostCrystalFir")` returned nil in that Studio session. The repo `.rbxm` is valid (PrimaryPart `ArtRoot`, same structure as `FrostIgloo`): a Studio art gap, not DECO3 code; the gate refuses correctly. Fix (`Steps/DecorPlace.lua` only):
   - Before granting, preflight every `DecorFootprint.ids()` entry with `ArtLibrary.find` on `ArtLibrary.root(ReplicatedStorage)`. Fail once with `missing art: <id>=<code>, …` plus the `ArtAssets` folder count.
   - Place and look loops collect failures per id and `check` once at the end (all 25 reported).
   - Keep `decorGate {clear=true}`; never force `open` in 92b (that would hide missing art).
   - Playtester on `missing art`: report `ArtAssets.Decor.FrostCrystalFir` presence, `ArtAssets` folder count, Rojo state; reconnect `rojo serve` at HEAD, rerun `{only={"92b"}}`; still missing → art fix task.
3. **Version asserts 26 → 27** in the BusinessState, DayCycle, DecorShop, Onboarding, Tutorial and SaveMigration tests: confirmed correct (`SCHEMA_VERSION` is 27).
4. **Expected:** headless 1214/1214 (no new tests); Studio unit runner 1204/1204; smoke 16/16; full 96/96 with 92b reporting all 25 models.
5. **DECISION_LOG text** (heading "2026-12-03 — planner: CM2-DECO3 rulings"):
   - R1: placeable only with a known footprint and `Decor/<id>` in ArtAssets (override `decorGate` for tests only); no placeholder goes live.
   - R2: footprint = envelope box turned by yaw (45°: halves (hx+hz)·√½; 90° swaps), inside the lot at its level, clear of KeepClear boxes, the netting zone, the break area, trees and other decor.
   - R3: customers walk through decor (stand's collision group); players collide with `Collider_Body`; the Light Arch stays solid until a later split.
   - R4: a placement id is `"decor:" .. requestId`, so a replay never places twice.
   - R5: on load, invalid or no-longer-valid placements go back to the crate (capped at 999); an owned item is never deleted.
   - R6: DECO3 sets `GameConfig.DecorShop.Enabled = true` (DECO1 R2). Numbers `MaxPlaced` 40, yaw 45°, ghost distance 4 are PROVISIONAL (CM2-28).
