# CM2-COCOA1 — Hot chocolate vending machine (schema 28)

`planner-high`, 2026-12-03. Base `c3f53e2` (DECO3 `b1d07bd`, schema 27). If something is missing, stop and report.

## Goal
Buy the Cocoa Machine once in the decor shop and place it like decor; while placed, about 1 in 4 customers takes a cup (+$25) before shopping, and about 10 % more customers come.

## Source of truth
Backlog (a)-(f) (`docs/BACKLOG_LATER.md` l. 22); DECISION_LOG 2026-11-30 "20 decorations…" (ruling 5, numbers, Addendum 3 (b)(2)); NET4 R1; DECO1 R1/R6; DECO3 R1-R5. Rulings (to DECISION_LOG, step 12):
- **R1** The machine is the placement item `CocoaMachine` in `decorPlacements`. Its only crate is the save flag `cocoaMachine` (count 1 when owned and not placed, else 0). Never in `decorInventory`, not one of the 20 decorations (CM2-35c must skip it); uses one of the 40 `MaxPlaced` slots.
- **R2** On sale = `GameConfig.CocoaMachine.Enabled` AND model `ArtAssets/Decor/CocoaMachine` (DECO1 `_decorGateOverride` true/false wins). Placeable = DECO3 R1. No Part placeholder goes live.
- **R3** Footprint 4 x 6 x 7 includes the standing pad. Stand spot = centre + front·`StandOffset`; face point = centre − front·`FaceOffset`. Lot-frame front = (facing·sin y, cos y), y = rad(yaw), facing = `Stocking.facing(plot centre Z)`. (From `DecorWorld` yaw `roadYaw + yaw`, art front −Z, and the `NpcPath.toWorld` z mirror.)
- **R4** One roll per visit, when browsing would start (after the ONB3 first-customer hold, before `npcDecide`); roll < `BuyChance` = buyer. A buyer walks to the stand spot, holds the cup `CupSeconds`, then browses and buys as today. Odds, review clock, patience and queue are untouched; the detour is left out of the max-visit cap.
- **R5** Cup paid at the machine once per visit id (session-only map): flat `CupPrice` to cash and revenue, history `CocoaCup`; never multiplied (storm, Golden Till, Cash Rush); nothing if the machine was picked up meanwhile.
- **R6** Boost: while placed, each arrival pass adds `rate × ArrivalBoost` to a separate extra credit (cap 1); at ≥ 1 one extra arrival through the same room and parking checks; none while a car is held.
- **R7** Schema 28 `cocoaMachine: boolean` (27→28 false); at most one machine placement, only when owned; normalize drops the rest (the flag keeps it in the crate).

## Implementer tier
Tier: L. Reason: schema 28 + migration, a purchase action, idempotent NPC money credits.

## Skill checks
- data: 27→28 migration and round trip tested; normalize, then strict validate; no NaN/inf.
- security: payload exactly `{}`; values only from server state/config; checks before the first change; members only; generic limiter; replay `DuplicateRequest`, one debit.
- npc-ai: decisions and money server-side; every new state has a timeout and exit; lost avatar/session still hard-removes.
- gui/l10n: en + de, labels ≤ 3 words, toast ≤ 5; ui_scan clean. luau: `--!strict`, mixin like `CompanyDecorPlace`.

## Shared files (CM2-PEDS runs in parallel)
Shared with PEDS: `GameConfig.lua`, `main.server.lua`, `tests/headless/run.luau`, `RunPlaytest.lua` (`"Cocoa"` after `"Passersby"` if present, else after `"Netting"`), `docs/TEST_PLAN.md`, `docs/TECHNICAL_ARCHITECTURE.md`: separate blocks only. PEDS has step 95, COCOA1 96; the second to land rebases.

## Files
New: `src/shared/CocoaMachine.lua`, `src/server/Services/CompanyCocoa.lua`, `tests/studio/Cases/{CocoaMachine,CompanyCocoa,CocoaVisit}_Test.lua`, `tests/studio/Playtest/Steps/Cocoa.lua`.
Change (also `tests/studio/Playtest/Steps/DecorPlace.lua`): `src/shared/{GameConfig,DecorFootprint,DecorPlacement,BusinessState,Protocol,Localization}.lua`; `src/server/Services/{CompanyStateService,CompanyDecorPlace,CustomerNpcService,CustomerNpcWorld,StudioTestService}.lua`, `src/server/main.server.lua`; `src/client/DecorShopPanel.lua`; `tests/headless/run.luau`; `tests/studio/Cases/{DecorPlacement,SaveMigration,Protocol,GameConfig}_Test.lua`; `tests/studio/Playtest/RunPlaytest.lua`; `docs/{GAME_DESIGN,TEST_PLAN,TECHNICAL_ARCHITECTURE,DECISION_LOG}.md`.

## Data and config
1. After `GameConfig.DecorPlacement`:
   `GameConfig.CocoaMachine = { Enabled = true, Id = "CocoaMachine", Price = 2500, BuyChance = 0.25, CupPrice = 25, ArrivalBoost = 0.10, sizeX = 4, sizeZ = 6, height = 7, StandOffset = 1.5, FaceOffset = 1.0, CupSeconds = 4 }`. Price, BuyChance, CupPrice, ArrivalBoost PROVISIONAL (DECISION_LOG); the rest planner values.
2. Save: `cocoaMachine: boolean` (R7); machine placements are `decorPlacements` entries.

## DECO2d model contract (art lane may build now)
- `Decor/CocoaMachine`: tier A, ≤ 2000 triangles, ≤ 10 MeshParts, envelope **X 4 × Z 6 × height 7**; otherwise the DECO2a contract (`ArtRoot` identity = footprint centre on the ground, front −Z, no light objects).
- Cabinet inside x −2..2, z 0..3; standing pad (snowy mat) inside z −3..0, height ≤ 0.2, not colliding. `Collider_Body` covers only the cabinet (about 3.6 × 6.6 × 2.6 at (0, 3.3, 1.6)).
- Lit front panel = Neon part named `Glow` (`LightWarm`; the only Neon, so DECO3's Neon rule holds); a visible cup nook with a cup in it.
- Attachments: `CupSpot` (0, 0, −1.5) where the customer stands (= `StandOffset`); `Dispenser` (0, 3.2, 0.1) the nook.
- `Props/CocoaCup`: tier B, ≤ 200 triangles, ≤ 2 MeshParts, envelope 0.5 × 0.5 × 0.6, attachment `Grip` (0, 0.3, 0), no collider, no collide/query/touch.
- Sources, previews and the MODEL_INTEGRATION section as DECO2a.

## Steps
1. **CocoaMachine.lua** (requires `GameConfig` only): `ID`; `isMachine(id): boolean`; `placed(state): Entry?` (first machine entry); `crateCount(state)` (R1); `isValid(state)` (R7); `spots(entry, facing: number): (Point, Point)` per R3; `isBuyer(roll: number): boolean` = roll < BuyChance.
2. **DecorFootprint**: `size(id)` returns the CocoaMachine size after the Footprints loop; `ids()` appends `CocoaMachine` last (26 ids); no new requires.
3. **DecorPlacement** (requires CocoaMachine):
   - Local `crateCount(state, id)` returns `CocoaMachine.crateCount(state)` for the machine.
   - `place`: for the machine, skip the `decorInventory` write; returned `count` 0.
   - `pickUp`: for the machine, skip the `DecorFull` check and the write; `count` 1.
   - `normalize`: keep a machine entry only if owned and none kept yet; a dropped one never goes to `decorInventory`.
4. **BusinessState**: `SCHEMA_VERSION = 28 -- CM2-COCOA1: cocoaMachine`; `new()` `cocoaMachine = false`; block `27 → 28`: `state.cocoaMachine = false`; same in the legacy v1 path; validate `CocoaMachine.isValid(state)` after `isPlacements`.
5. **Protocol**: `CocoaBuy = "Cocoa.Buy" -- CM2-COCOA1 (companies:handle)`, in `actionSet`; validator: payload `next(payload) ~= nil` → `UnexpectedField`.
6. **CompanyCocoa.lua** mixin (install after `CompanyDecorPlace`):
   - `:cocoaOnSale()` (R2, `artRoot()` as DECO1).
   - `:_buyCocoa(state)`: checks in order not on sale `UnknownItem`, owned `AlreadyOwned`, cash < Price `InsufficientFunds`. Then `cash −= Price; spent += Price; record "CocoaPurchase" −Price; cocoaMachine = true`; return `{ price, cash }`.
   - `:cocoaView(state)` = `{ onSale, price = Price, owned, placed = placed(state) ~= nil }`.
   - `:cocoaArrivalBoost(companyId)`: ArrivalBoost if available and placed, else 0.
   - `:npcCocoaRoll(companyId, visitId, facing)`: in `_withSession`, no revision. In order: no session `CompanyUnavailable`; facing not ±1 `BadFacing`; no claim (`self:_npcClaimOf`) `NoClaim`; in `session.cocoaVisits` (lazy) `AlreadyRolled`. Prune keys without a claim. No machine → mark "skip", `NoMachine`. Roll = `self._cocoaRollOverride` or `self._randomRoll()`. Buyer → "buyer", return `true, { stand, face }` (spots); else "skip", `NoBuy`.
   - `:npcCocoaBuy(companyId, visitId)`: check in order no session, `NoClaim`, status "paid" `AlreadyPaid`, not "buyer" `NotBuyer`, machine not placed → "skip", `NoMachine`.
     Then `cash += CupPrice; revenue += CupPrice; record "CocoaCup" CupPrice`; "paid"; revision +1; dirty. After the section `pcall(self._cocoaSold, companyId, CupPrice)` ; return `{ cupPrice, cash }`.
   - `:setCocoaSoldHandler(h)`. Studio only: `:setCocoaRollForTest(roll: number?)` ; `:setCocoaOwnedForTest(companyId, owned)` (false also removes the placement, `_notifyDecor`; revision +1, dirty).
7. **CompanyStateService**:
   - Require + install; `function CompanyStateService:_npcClaimOf(session, visitId) return claimOf(session, visitId) end`.
   - `MEMBER_ACTIONS[CocoaBuy]`; `_dispatch` branch after `DecorPickUp`: `self:_buyCocoa(state)`.
   - GetSummary `cocoa = self:cocoaView(state), -- CM2-COCOA1`; `snapshotForTest` gets `cocoaMachine`.
   - **CompanyDecorPlace** `setDecorCrateForTest`: return false for the machine id.
8. **CustomerNpcService**:
   - Fsm: `WalkingToCocoa = { timeout = Npc.LegTimeoutSeconds, onTimeout = "DrinkingCocoa" }` (in `LEG_STATES`, `GIVE_UP_STATES`); `DrinkingCocoa = { timeout = CocoaMachine.CupSeconds, onTimeout = "Browsing" }` (in `GIVE_UP_STATES`).
   - `newVisit` fields `cocoaRolled = false, cocoaStand, cocoaFace, cocoaStartedAt, cocoaSeconds = 0, cocoaPaid = false`.
   - `ENTRY.Browsing`, right after the WaitingForStock branch: if not loadTest and not `cocoaRolled`, set `cocoaRolled = true`; if `self:_cocoaDetour(visit)` then `_enter("WalkingToCocoa")` and return.
   - `_cocoaDetour`: false if the companies method is missing (old fakes), `_call("plotFacing", plotId)` is not a number or the roll fails; else stores stand/face, true.
   - `ENTRY.WalkingToCocoa`: `cocoaStartedAt = now`; `_startRoute(visit, cocoaStand, now)`.
   - `ENTRY.DrinkingCocoa`: `npcCocoaBuy` ok → `cocoaPaid`, `face` `cocoaFace`, `holdCup`; else `cocoaSeconds`, `_enter("Browsing")`. `STEP.DrinkingCocoa`: timeout → `dropCup`, `cocoaSeconds = now − cocoaStartedAt`, `_enter("Browsing")`.
   - `_step` max-visit check also subtracts `visit.cocoaSeconds`. `snapshot()` adds `cocoaPaid`.
   - `Steps/DecorPlace.lua` 92b: skip `CocoaMachine` in its `ids()` loop (it stays 25; step 96 (g) checks the machine).
   - Arrival (R6): `self._arrivalExtra = {}` (pruned with `_arrivalCredit`, cleared in `resetForTest`); `_boostOf(companyId)` (pcall; 0 if missing or bad; clamp 0..1).
   - In `arrivalPass`, after `_arrivalCredit[companyId] = credit`: if boost > 0, set `extra = min(1, extra + _rateOf·boost)`. If `extra ≥ 1 − 1e-9`, `_held[companyId] == nil` and `_hasRoom(plotId)`, then `_arrive(companyId, plotId, nil, nil)`; on ok `spawned += 1; extra −= 1`. Store it; boost 0 → `_arrivalExtra[companyId] = nil`.
9. **CustomerNpcWorld**:
   - `plotFacing(plotId)` = `Stocking.facing(center.Z)` via `centerPoint`.
   - `holdCup(visitId)`: model `CocoaCup` = clone of `Props/CocoaCup`, else (warn once) Part cylinder 0.6 × 0.45 × 0.45 rgb 240,236,228 + top disc 0.05 × 0.38 × 0.38 rgb 92,58,38; unanchored, no collide/query/touch, Massless; pivot `root.CFrame * CFrame.new(0.7, 0.1, -0.9)`, welded to `HumanoidRootPart` as `attachNpcTree`.
   - `dropCup(visitId)` destroys it.
10. **main.server.lua**: `companies:setCocoaSoldHandler`: for every player on the save `tell(player, "cocoaCupToast", UiTheme.formatMoney(amount))`. StudioTestService gets the commands `cocoaRoll {mode = "buy"|"skip"|"auto"}` (0 / 1 / nil) and `cocoaOwned {owned, userId?}`, with failures as in `decorCrate`.
11. **Client** `DecorShopPanel`: rail shown when `#items > 0` or `summary.cocoa.onSale`; cell `Item_CocoaMachine` after the decor rows (`buildCell`, key `decorNameCocoaMachine`), price `cocoa.price`, `Owned` = `cocoaOwned` when owned else ""; button on when not inFlight, not owned, cash ≥ price → `context.request("Cocoa.Buy", {})`; ok `decorBought`, `AlreadyOwned` `shopErrorOwned`, else `ERROR_KEYS`. Crate, place mode, prompt and WorldLabels work unchanged via `DecorFootprint`.
    - **Localization** en/de: `decorNameCocoaMachine` Cocoa Machine / Kakao-Automat; `cocoaOwned` Yours! / Gehört dir!; `cocoaCupToast` +$%s cocoa / +$%s Kakao.
12. **Docs**, one line each: GAME_DESIGN, TEST_PLAN 96, TECHNICAL_ARCHITECTURE §4 (schema 28), DECISION_LOG "CM2-COCOA1 R1-R7"; queue 96 (g) for DECO2d.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| GameConfig_Test | cocoa machine config | values of Data 1; Id not in DecorShop/Advent/Event decor |
| DecorPlacement_Test | (change) | `#ids` 26, machine last |
| CocoaMachine_Test | footprint | size 4/6/7, in `ids()` |
| | crate count | 0 unowned, 1 owned, 0 placed |
| | place and pick up | machine never written to `decorInventory`; second place `NotInCrate`; pickUp count 1 |
| | normalize | unowned → dropped; two → one kept; inventory untouched; validate passes |
| | isValid | bad flag, 2 entries, entry without ownership → false |
| | spots | facing 1 and −1 × yaw 0, 90, 45: stand and face points by R3 |
| | isBuyer | 0.2499 true, 0.25 false |
| SaveMigration_Test | 27 → 28 | `cocoaMachine` false, schema 28, validates |
| | round trip | owned + placed survives encode/load |
| Protocol_Test | Cocoa.Buy payload | `{}` ok; `{x=1}` `UnexpectedField` |
| CompanyCocoa_Test | buy | via `handle`: −2500 once, owned, history `CocoaPurchase` |
| | replay | same requestId `DuplicateRequest`, no debit |
| | owned | new requestId `AlreadyOwned` |
| | refusals | `InsufficientFunds`; gate override false `UnknownItem`; visitor rejected |
| | views | summary `cocoa`; `decorCrate` lists the machine x1; `setDecorCrateForTest` refuses it |
| | seeded rate | `Random.new(7)` roll, 2000 arrive/roll/depart cycles: rate in [0.22, 0.28] |
| | once per visit | second roll `AlreadyRolled`; no claim `NoClaim`; not placed `NoMachine` |
| | cup once | buyer: +25 cash and revenue; second `AlreadyPaid`; storm forced 2 still +25 |
| | machine removed | roll buyer, pick up, buy `NoMachine`, cash unchanged |
| | boost | 0 unplaced, 0.10 placed |
| CocoaVisit_Test | buyer detour | override 0: WalkingToCocoa→DrinkingCocoa→Browsing; at stand; `holdCup`, `dropCup`; +25 once; tree sale completes |
| | no buyer | override 1: no cocoa states |
| | removed mid-walk | no credit, no `holdCup`, browses, visit completes |
| | day boost | fake companies, 100 passes, rate 1: 100 → 110 spawns |
| | night boost | rate 0.5: ratio with/without in [1.08, 1.12] |
| | caps | maxPerPlot 3 never exceeded; no extra while held |

NPC tests go in `CocoaVisit_Test` with a harness copied from `CustomerNpcService_Test` (over 800 lines). Expected `1280/1280` (1253 + 27).

## Playtest (Studio, via playtester) — Studio now (save, money, world wiring)
Step `96 COCOA_MACHINE` (needs 03, 92), `Steps/Cocoa.lua`; customers paused; `cocoaOwned {owned=false}`, `decorClear`; without `Decor/CocoaMachine`: `decorGate {open=true}`, record "Primitive".
1. (a) cash 10000 → `Cocoa.Buy {}` ok, 7500; same requestId `DuplicateRequest`, new one `AlreadyOwned`, cash 7500.
2. (b) Crate lists `CocoaMachine` x1; `Decor.Place` at DECO3 `freeSpot` (back area, yaw 0) ok; `Decor_<id>` has ItemId CocoaMachine.
3. (c) `cocoaRoll {mode="buy"}`, `npcVisit {profile=1}`: within 40 s `DrinkingCocoa`, root ≤ 2.5 studs (XZ) from `CupSpot` (art) or the R3 stand point, `CocoaCup` child, cash exactly +25 within 2 s; within 6 s `Browsing`, cup gone; within 150 s the visit leaves, no snap on the cocoa leg.
4. (d) `cocoaRoll {mode="skip"}`: next `npcVisit` has no cocoa state. 5. (e) `Decor.PickUp` → crate x1; flush + rejoin → owned.
6. (f) Cleanup always: `cocoaRoll {mode="auto"}`, `cocoaOwned {owned=false}`, `decorClear`, `decorGate {clear=true}`.
7. (g) After DECO2d: look check at yaw 0 and 90, panel lit, customer on the pad facing it (screenshots).
Then the smoke run plus step 96, then `runPlaytest {mode="full"}` (backlog (f)).

## Acceptance
- `lune run tools/check.luau` PASS, `1281/1281`.
- Backlog (a)-(f); Studio 96 (a)-(f) PASS ("Art"/"Primitive" recorded); full playtest PASS; nothing sold or placeable without `Decor/CocoaMachine`.

## Out of scope
The DECO2d model; selling back; a second machine; a world "+$" billboard (the toast is the pop); 35c appeal; balance (CM2-28).

## Amendment 1 (2026-12-03, check 1289/1290)
1. `CustomerNpcService_Test` "every state has a positive timeout and a known exit": `expect.equal(count, 14)` → `16`.
2. Cup on every exit: in `CustomerNpcService:_enter`, next to the CheckingOut line, add `if visit.state == "DrinkingCocoa" and state ~= "DrinkingCocoa" then self:_call("dropCup", visit.id) end`. Remove the `dropCup` from `STEP.DrinkingCocoa`: one drop per exit (timeout, give-up, max-visit, Departing). `WalkingToCocoa` holds no cup. New test `CocoaVisit_Test` "giving up while drinking drops the cup": override 0, `runUntil` `DrinkingCocoa`, `giveUpForTest` → exactly one `dropCup` call after `holdCup` and before `despawn`.
3. Confirmed: change the schema-version asserts from 27 to 28 in BusinessState (8), DayCycle (1), DecorShop (1), Onboarding (1), SaveMigration (4) and Tutorial (2) `_Test` files, as DECO3; only the number.
4. Accepted:
   - private helpers;
   - a separate normalize loop for the machine, where a dropped machine entry is not counted as "returned" (it never re-enters `decorInventory`);
   - the `DecorPlacement_Test` id loop accepting `CocoaMachine`;
   - the seeded fallback roll sequence, provided it is deterministic for one seed;
   - step 96 (g) left to the playtester, since it is the DECO2d look check.
5. DECISION_LOG text for the reviewer ("2026-12-03 — planner: CM2-COCOA1 rulings"):
   - R1: the Cocoa Machine is the placement item `CocoaMachine` in `decorPlacements`. Its crate is the save flag `cocoaMachine` (1 when owned and not placed). It is never in `decorInventory` and is not one of the 20 decorations (CM2-35c skips it). It uses one of the 40 placement slots.
   - R2: it is on sale only while `GameConfig.CocoaMachine.Enabled` is true and the model `Decor/CocoaMachine` exists (the DECO1 test override wins). Placeable as DECO3 R1. No Part placeholder goes live.
   - R3: footprint 4 x 6 x 7 including the standing pad. The customer stands at centre + front·1.5; lot-frame front = (facing·sin yaw, cos yaw).
   - R4: one server roll per visit before the tree decision (after the first-customer hold). A buyer (roll < 0.25) walks to the machine, holds a cup for 4 s, then shops as before. Odds, reviews, patience and the queue are unchanged.
   - R5: the cup pays a flat $25 to cash and revenue once per visit id. Storm, Golden Till and Cash Rush never multiply it. Nothing is paid if the machine was picked up meanwhile. The cup is dropped on every exit from drinking.
   - R6: while the machine is placed, each arrival pass adds rate × 0.10 to a separate extra credit capped at 1. Extra arrivals obey the existing room and parking limits; none while a car is held.
   - R7: schema 28 adds `cocoaMachine` (false on migration). A save may have at most one machine placement, and only when owned. Load drops the rest.
   - Price $2,500, chance 0.25, cup $25, boost 0.10: PROVISIONAL (CM2-28).
6. Expected `lune run tools/check.luau`: `1291/1291` (1290 + 1 new test).
