# CM2-SAVETOLERANT — saves keep unknown ids instead of failing to load

Pipeline `cm2-task`: `planner-high` -> `implementer-opus` -> `playtester` -> `reviewer`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A save from a newer build (known schema, unknown ids: decor, species, sizes, boosts, tutorial steps, levels above the maximum) loads, plays and saves. Unknown entries move into one opaque field `unknownHeld`, are ignored at runtime, written back unchanged, and put back by a later build that knows them. In RC10 so a hotfix revert never locks saves.

## Source of truth
- DECISION_LOG 2026-12-05 "base-chat ruling: CM2-SAVETOLERANT into RC10" (this task; lean design, round trip 31/32).
- Studio: `DecorSnowGlobe` in the crate on a build without DECORECON-b -> `isDecorInventory` false -> `MigrationFailed:InvalidState`.
- Backlog 38d (on `wip/CM2-SPT-EVENT`).
- Base: `origin/wip/CM2-32-33b` @ acff610 (contains G9d-b 40270ad and `main`; schema 32; headless 1650/1650).

## Implementer tier
Tier: L. Reason: save migration and validation path (`BusinessState.migrate/validate`), data loss risk.

## Skill checks
- roblox-data: migrate, then reconcile; one bad value must not fail the whole load; no NaN/inf written (moved values are copied, never computed).
- roblox-data/server-data: read-modify-write stays in `UpdateAsync`, locks unchanged; Studio reads use `UseCache = false`; the higher-schema refusal stays inside the transform (no write).
- `--!strict` new module, migrate stays pure; `unknownHeld` never comes from a client nor is used at runtime.

## Survey: which validate paths reject unknown entries
| Save part | Today | Decision |
|---|---|---|
| `decorInventory` keys | reject (`isDecorInventory`) | HOLD `decor` |
| `decorPlacements` itemId | silently DROPPED by `DecorPlacement.normalize` (data loss) | HOLD `placedDecor` |
| `bays[i]` species, sizes, bay index > `Receiving.BayCount` | reject (`validBays`) | HOLD `stock` |
| `layout.placements` tree species/size | not validated; runtime looks up config (nil) | HOLD `trees` |
| `customerOrders` species/size | reject (`validCustomerOrders`) | HOLD `customerOrders` |
| `pendingOrders` species/size | not validated; sent to client (`deliverySummary`) | HOLD `supplierOrders` |
| `purchases.boosts` key ≠ CashX2 | reject (`Purchases.isValid`) | HOLD `boosts` |
| `tutorial.step` unknown | reject (`Tutorial.isValid`) | HOLD `tutorial`, live = `Tutorial.new(false)` |
| `progression` lotExpansion/parkingTier/hqLevel/electricNetter above max | reject (`validProgression`) | HOLD `progression`, live clamped to max |
| `onboarding.goalStep` > ladder | reject (`GoalLadder.isStep`) | HOLD `goalStep`, live = `GoalLadder.count()` |
| `purchases.owned`, `eventPurchases`, `mediumPrices`, `supplier.stock/demand`, extra staff roles, top-level fields | format-only | stay in place (test) |
| Ledger `productKey`; unknown product receipt | format-only; `NotProcessedYet` | unchanged |
| Profile (`musicTrack` 0..4, `daily`/`advent` keys) | strict | out of scope: SEASON2 S4/S10 keep them |
| `schemaVersion` higher than the build | `UnsupportedSchema`, no write | unchanged (see Step 4) |

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/SaveTolerance.lua` | New | `hold`, `restore`, `isValid` |
| `src/shared/BusinessState.lua` | Change | wiring in `migrate`, one line in `validate` |
| `src/shared/AdventCalendar.lua` | Change | `AdventCalendar.isDecorItem` public (same body as the local) |
| `src/shared/Tutorial.lua` | Change | `Tutorial.isStep(step: unknown): boolean` = `stepIndex(step) ~= nil` |
| `src/shared/Purchases.lua` | Change | `Purchases.BOOST_KEYS = { CashX2 = true }`; `isValid` loop uses it |
| `src/server/Services/StudioTestService.lua` | Change | hook `saveTolerance` |
| `tests/studio/Playtest/Steps/SaveTolerant.lua` | New | step `106 SAVE_TOLERANT` |
| `tests/studio/Playtest/RunPlaytest.lua` | Change | install `"SaveTolerant", -- CM2-SAVETOLERANT` after `"HqMove"` |
| `tests/studio/Cases/SaveTolerance_Test.lua` | New | 9 tests |
| `tests/studio/Cases/SaveMigration_Test.lua` | Change | +3 tests |
| `docs/TECHNICAL_ARCHITECTURE.md`, `docs/TEST_PLAN.md` | Change | save section: `unknownHeld` and the higher-schema rule; one bullet with step 106 |

## Data and config
No schema bump (optional field, CM2-VIP precedent); `SCHEMA_VERSION` stays 32; `BusinessState.new` does not create the field.
```
state.unknownHeld = nil | {           -- sub-keys optional; empty ones and an empty root are nil
  decor = { [itemId]: any },          -- the crate count as stored
  placedDecor = { entry },            -- decorPlacements entries, as stored, in save order
  stock = { { bay: any, speciesId: any, sizeId: any, quantity: any } },
  trees = { [placementId]: placement },
  customerOrders = { [key]: order },
  supplierOrders = { [orderId]: order },
  boosts = { [key]: any },
  tutorial = table,                   -- the whole stored tutorial table
  progression = { [field]: integer }, -- lotExpansion | parkingTier | hqLevel | electricNetter
  goalStep = integer,
}
```
`SaveTolerance.MIN_SCHEMA = 29` (older saves cannot hold future ids; their chain steps reshape fields).

## Steps
1. **Predicates** (local in `SaveTolerance`):
   - `unknownDecor(id)`: `type(id) == "string" and not AdventCalendar.isDecorItem(id)`.
   - `unknownPlaced(entry)`: table, `type(entry.itemId) == "string"`, `DecorFootprint.size(entry.itemId) == nil`.
   - `unknownSpecies(s)`: `type(s) == "string" and s ~= "" and GameConfig.Trees[s] == nil`; `unknownSize(z)`: `type(z) == "string" and not GameConfig.isValidSize(z)`.
   - `unknownTree(p)` / `unknownOrder(o)`: table and (`unknownSpecies(x.speciesId) or unknownSize(x.sizeId)`).
   - Progression maxima: `lotExpansion` `GameConfig.Progression.LotExpansion.maxLevel`, `parkingTier` `.Parking.maxTier`, `hqLevel` `.HQ.maxLevel`, `electricNetter` 1.
2. **`SaveTolerance.hold(state): number`** (count of moved entries; pure, never errors on any shape; skips a part whose container is not a table). Moves, in this order:
   - `decorInventory[id]` with `unknownDecor` -> `held.decor[id]` (two integers sum, else live replaces); removed.
   - `decorPlacements` (`ipairs`) with `unknownPlaced` -> appended to `held.placedDecor`; live array rebuilt in order without them.
   - Bays: integer keys outside `1..Receiving.BayCount` with a table bay (ascending) -> each `counts` pair (sizes sorted by `tostring`) as `{bay = key, speciesId, sizeId, quantity}` into `held.stock`, key removed. Bays `1..BayCount`: `unknownSpecies(bay.speciesId)` -> all pairs to `held.stock` (bay = index), bay becomes `{ speciesId = "", counts = {} }`; known species -> only pairs with `unknownSize(sizeId)`.
   - `layout.placements[id]` with `unknownTree` -> `held.trees[id]` (live value replaces on a key clash), removed.
   - `customerOrders[key]` and `pendingOrders[key]` with `unknownOrder` -> `held.customerOrders[key]` / `held.supplierOrders[key]`, removed.
   - `purchases.boosts[key]` with `Purchases.BOOST_KEYS[key] == nil` -> `held.boosts[key]`, removed.
   - `tutorial` table whose `step` is a string and `not Tutorial.isStep(step)` -> `held.tutorial`; live `Tutorial.new(false)`.
   - Each progression field that is an integer above its maximum -> `held.progression[field] = math.max(held value or value, value)`; live = maximum.
   - `onboarding.goalStep` integer > `GoalLadder.count()` -> `held.goalStep` (keep the larger); live = `GoalLadder.count()`.
   Values move by reference, never rebuilt; `unknownHeld` is created only when something moves.
3. **`SaveTolerance.restore(state): number`** (count restored; no-op without `unknownHeld`):
   - `decor[id]`: `AdventCalendar.isDecorItem(id)` and integer ≥ 1 -> `decorInventory[id] = math.min((live or 0) + count, GameConfig.Advent.DecorMaxCount)`.
   - `placedDecor`: size known -> appended to `decorPlacements` (the later `DecorPlacement.normalize` returns a misfit to the crate).
   - `trees`: known -> a stock entry `{bay = nil, speciesId, sizeId, quantity = 1}` appended to `stock` (never back on the lot: the spot may be taken).
   - `stock` (in list order): species and size known, quantity integer ≥ 1 -> target bay: `entry.bay` if in `1..BayCount` and that bay has the species or is empty (`""` and no counts); else the first bay with the species; else the first empty bay; none -> stays held. Add `math.min(quantity, 1000 - (counts[sizeId] or 0))`, set the bay species; the remainder stays held with the reduced quantity.
   - `customerOrders[key]`: known, key free, count < `MaxOpenCustomerOrders`, `parkingSpace` unused -> put back.
   - `supplierOrders[key]`: known, key free -> put back (`Receiving.normalize` assigns a bay).
   - `boosts[key]`: in `Purchases.BOOST_KEYS` and live key nil -> put back.
   - `tutorial`: `Tutorial.isStep(held.tutorial.step)` -> `state.tutorial = held.tutorial`.
   - `progression[field]` ≤ this build's maximum -> live = `math.max(live, held)`; `goalStep` ≤ `GoalLadder.count()` -> live = `math.max(live or 0, held)`.
   - Clean empty sub-tables / root.
4. **`SaveTolerance.isValid(value)`**: `value == nil or type(value) == "table"` (opaque; never deep-checked, so it can never lock a save).
5. **Wiring in `BusinessState.migrate`** (require `SaveTolerance`):
   - Right after the `type(state) ~= "table"` guard: `if isFiniteInteger(state.schemaVersion) and state.schemaVersion >= SaveTolerance.MIN_SCHEMA and state.schemaVersion < BusinessState.SCHEMA_VERSION then SaveTolerance.hold(state) end` (before the chain steps, so `clearCheckoutBoxes` never meets an unknown decor id).
   - First lines of the `== SCHEMA_VERSION` branch, before `pruneCompletedOrders`: `SaveTolerance.restore(state)` then `SaveTolerance.hold(state)`.
   - A higher `schemaVersion` reaches neither call: still `nil, "UnsupportedSchema"`, `load` errors inside `UpdateAsync`, nothing written (`LoadFailed:MigrationFailed:UnsupportedSchema`). Comment it.
6. **`BusinessState.validate`**: after the `EventCalendar.isPurchases` check: `if not SaveTolerance.isValid(state.unknownHeld) then return false end -- CM2-SAVETOLERANT`.
7. `PersistenceService` unchanged (`copyState` = `table.clone`, the field persists); confirm no code rebuilds the state from a field list (grep `session.state =`), else stop and report.
8. **Studio hook** `saveTolerance {userId?, op}` (StudioTestService, next to `lockSave`; uses `updateSaveRecord`, `companies:flushDirty(true)`, `saveSlots:play(userId, saveId, {reload = true})`; `BadArgument` for another op):
   - `"inject"`: flush; transform the active save record: `decorInventory.StudioFutureDecor = 2`; append `{id = "studio-future-1", itemId = "StudioFutureDecor", x = 0, z = 0, yaw = 0}` to `decorPlacements`; `layout.placements["studio-future-tree"] = {speciesId = "StudioFutureFir", sizeId = "Medium", transform = {x = 0, y = 0, z = 0, rotation = 0}}`; `pendingOrders["studio-future-order"] = {speciesId = "StudioFutureFir", sizeId = "Medium", quantity = 1, status = "Pending", dueAt = 0, createdAt = 0}`; `purchases.boosts.StudioFutureBoost = 60`; then reload. Returns `{ok}`.
   - `"read"`: `GetAsync` (`UseCache = false`); returns `{held = record.unknownHeld, crateHas = decorInventory.StudioFutureDecor ~= nil, json = JSONEncode(held)}`.
   - `"clear"`: flush; transform `record.unknownHeld = nil`; reload.

## Tests (headless)
`SaveTolerance_Test.lua` (helpers: a valid `BusinessState.new("save:x", 42)` state; unknown ids `FutureDecor`, `FutureFir`, size `Huge`, boost `FutureBoost`, step `FutureStep`):
| Test name | Asserts |
|---|---|
| holds unknown decor | crate 2 + placement `FutureDecor` -> validate true, `held.decor.FutureDecor == 2`, `held.placedDecor[1]` same entry, live without it, known decor untouched |
| holds unknown species and sizes | bay 2 `FutureFir`, bay 1 Douglas `Huge`, tree, customer and supplier order `FutureFir` -> all held, bay 2 empty, Douglas Medium unchanged |
| holds an extra bay | `bays[BayCount + 1]` -> `held.stock[1].bay == BayCount + 1`, validate true |
| holds boost, step, levels | `FutureBoost`, `FutureStep`, `lotExpansion = max + 1`, `goalStep = count + 2` -> held; live `Done`, max, count; validate true |
| format-only parts stay in place | `owned.FutureProduct`, unknown event in `eventPurchases`, `mediumPrices`/`supplier.stock` `FutureFir`, `staff.FutureRole`, top-level `futureField` -> ok, in place, no `unknownHeld` |
| round trip at the current schema | migrate -> `cash += 10` -> deep copy -> migrate twice -> `held` deep-equal to the first load, no duplicates, cash and known data intact |
| restore puts known entries back | held known ids (decor, Douglas stock and tree, supplier order, `CashX2`, `Tutorial.Steps[2]`, levels ≤ max) -> all back, crate capped at `DecorMaxCount`, tree in a bay, `unknownHeld == nil` |
| restore keeps what does not fit | all bays hold other species; customer order with a taken `parkingSpace` -> both stay held, validate true |
| clean save has no field | a fresh state migrates with `unknownHeld == nil`; `isValid(5)` false, `isValid(nil)` and `isValid({})` true |

`SaveMigration_Test.lua` +3:
| Test name | Asserts |
|---|---|
| schema 31 with unknown ids migrates to 32 and keeps them | `schemaVersion = 31`, `hqPlacement = nil`, `FutureDecor` crate and placement in the Checkout2 KeepClear box, `FutureFir` bay -> 32, held intact |
| higher schema stays refused and untouched | record `schemaVersion = SCHEMA_VERSION + 1` in the fake store -> `load` returns `LoadFailed:...UnsupportedSchema`, stored record deep-equal to before, no `_session` |
| persistence keeps unknown ids over load, save, load | fake store, `FutureDecor` + `FutureFir` -> `load`, cash +1, `save`, `release`: raw `unknownHeld` equal; second `load` ok |

Expected count on acff610: **1662/1662** (1650 + 12). After the merge with `main`: `main`'s count + 12.

## Playtest (Studio, via playtester)
Now (saves; `cm2-task` step 3): smoke run + step `106 SAVE_TOLERANT` (`Steps/SaveTolerant.lua`, needs `03`, after `105`; cleanup always runs `saveTolerance {op = "clear"}`):
1. `saveTolerance {op = "inject"}` ok -> the player is back on the plot within 10 s.
2. `read`: `decor.StudioFutureDecor == 2`, `placedDecor[1].id == "studio-future-1"`, `trees["studio-future-tree"]`, `supplierOrders["studio-future-order"]`, `boosts.StudioFutureBoost == 60`, `crateHas == false`, else FAIL "held missing: <key>"; no `StudioFutureFir` model or Receiving row, no client error.
3. Play: `ensureDouglas(1)` and one `npcVisit` sold (as in step 105), cash rises.
4. `flush`, `rejoin`, `read` again: `json` equal to step 2's, else FAIL "held changed after rejoin".
5. Cleanup: `clear`; `read` -> `held == nil`.

## Acceptance
- `lune run tools/check.luau` PASS, tests 1662/1662 (on acff610).
- All tests above and step 106 PASS (schema 31/32 round trip, restore, higher schema refused without a write, no bump, fresh saves without `unknownHeld`).

## Merge onto main (after G9d-b and 32/33b land)
No rebase or force-push: `git fetch`, `git merge origin/main` into `wip/CM2-SAVETOLERANT` (first `origin/wip/CM2-32-33b` if it got new amendments). Conflicts expected in `migrate` (keep both; the guard uses `SCHEMA_VERSION`, no literal), `validate`, `RunPlaytest`, TEST_PLAN; count = `main` + 12. REBIRTH at its merge: step `106` -> `107`, `restore`/`hold` stay first in the current branch, `Rebirth.normalize` after them.

## Time vs freeze (Sun 2026-12-06 12:00 CET)
Implement 2 h, review 45 min, Studio 45 min, merge 20 min: about 4 h, green Sunday morning; else it slips and keeps the slot before REBIRTH.

## Out of scope
- Downgrading a higher schema (REBIRTH's schema 33 save stays refused on RC10: see DECISION_LOG entry).
- Player profile store, purchase ledger, leaderboards (survey above).
- Extra keys inside a placement entry (normalize returns it to the crate, item kept); the existing open-order trim.
- A held-size cap (entries come only from the save and do not grow across loads).

## Amendment 1 (2026-12-05)
Cause: `play {reload = true}` leaves first (`_leaveActive` -> `unloadCompany` -> `_save`); the final save writes the live state over the edited record. Ruling: option (a), leave first; no `CompanyStateService` change. Test-only code stays inside `StudioTestService` (Studio test hooks only), like `lockSave`/`leaveSave`.

**Step 8 replaced.** Hook `saveTolerance {userId: number, op}` (`BadArgument` if `userId` is not a number or `op` is not `inject`/`read`/`clear`; `NoPlayer` without `realPlayer(userId)`; `NoActiveSave` as in `rejoin`). Helper `editAndReplay(userId, saveId, companyId, transform)` for `inject` and `clear`:
1. `plotId = player:GetAttribute("PlotId")`.
2. `saveSlots:leave(userId)` (not final: final save, lock released). On `false, err`: `saveSlots:play(userId, saveId)`, return `failure(tostring(err))`.
3. `companies:isAvailable(companyId)` still true (another player keeps the session): `saveSlots:play(userId, saveId)`, return `failure("SaveInUse")`.
4. `updateSaveRecord(saveId, fn)`: `fn` returns nil when `previous` is not a table or `previous._session ~= nil`, else applies `transform(previous)`, sets a local `applied = true`, returns `previous`.
5. Always `saveSlots:play(userId, saveId, if type(plotId) == "string" then { plotId = plotId } else nil)`; a `false` result -> `failure(tostring(playError))`.
6. Store error -> that failure; `applied` false -> `failure("NotApplied")`; else `success()`.
No `flushDirty` call (the leave saves). `inject` transform: the five edits of the old step 8. `clear`: `record.unknownHeld = nil`. `read` unchanged.

**Playtest step 1 replaced:** `inject` ok -> within 10 s `ActiveSaveId` is the save and `PlotId` equals the value before the hook, else FAIL "not back on the plot". Cleanup `clear` checks the same.

**Test change** (`persistence keeps unknown ids over load, save, load`): the stored record also gets top-level `futureField = { note = "x", n = 7 }`; after `save`/`release` the raw record's `futureField` deep-equals it; after the second `load` the session state's `futureField` deep-equals it (DECISION_LOG base-chat ruling: unknown top-level fields stay through load and save). Still 1 test; count stays 1662.

**Implementer decisions (steps 1-7), all accepted:**
| Decision | Ruling |
|---|---|
| public `isDecorItem` calls the local | accepted |
| held placements removed in place | accepted if save order is kept and the array stays dense |
| keys sorted by `tostring` | accepted (deterministic order) |
| non-table `unknownHeld` -> no hold, validate refuses | accepted (corrupt record, today's behaviour) |
| extra bay key removed only once all counts are held | accepted |
| restore: missing/non-integer live value = 0 | accepted |
| `""` bay moves no unknown sizes | accepted (such a bay is invalid in every build) |

**Remaining steps:** 8 (above), Studio step file + `RunPlaytest` line, both test files, docs (Files table), `lune run tools/check.luau` 1662/1662.

## Amendment 2 (2026-12-05)
**1. Step 106 part 4: deep compare.** Review risk (moderate): `JSONEncode` key order follows the live table's iteration at each save, so equal content can give a different string and a false FAIL. `ctx.sameTable` is shallow (`==` per key; nested `held` tables are new on every `GetAsync`), so do not use it here.
- `Steps/SaveTolerant.lua`: add a local `deepSame(a: any, b: any, path: string): string?` that returns nil when equal, else the first differing path (`"held.decor.StudioFutureDecor"`). Rule: `type(a) ~= type(b)` -> differs; non-table -> `a == b`; table -> the union of keys of both sides (no order), recurse with `path .. "." .. tostring(key)`.
- Part 4: `local diff = deepSame(first.held, again.held, "held")`; `check(diff == nil, ctx.clip(string.format("held changed after rejoin: %s (before %s, after %s)", tostring(diff), tostring(first.json), tostring(again.json))))`. `json` appears only in this message, never compared.
- Hook `read` and the hook return shape unchanged. Header comment of the step file: "the json equals" -> "the held table deep-equals".
- Studio-only change: headless count unaffected.

**2. Merge `origin/wip/CM2-32-33b` before the Studio run** (c62c559; contains G9d-b 40270ad and main cddb98c). Order: commit and push the deep-compare change first, then:
1. `git fetch`; `git merge origin/wip/CM2-32-33b` into `wip/CM2-SAVETOLERANT` (no rebase, no force-push). If `origin/wip/CM2-32-33b` moved past c62c559, merge the new head and report the SHA.
2. Expected (dry run `git merge-tree` on 42be47b): code, `TEST_PLAN`, `TECHNICAL_ARCHITECTURE`, `run.luau` auto-merge; conflicts only in `docs/BACKLOG_INDEX.md`, `CLAUDE_BACKLOG.md`, `DECISION_LOG.md`, `PROGRESS.md`. Resolve all by keeping both sides (entries of both branches, newest-first order kept; BACKLOG_INDEX: both rows, each with its own status).
3. If `migrate`, `validate`, `RunPlaytest`/step registration or `TEST_PLAN` do conflict after all: keep both sides. `migrate`: the `SaveTolerance.hold` guard stays right after the `type(state) ~= "table"` guard, before the 29->31->32 chain steps; `restore` then `hold` stay the first lines of the `== SCHEMA_VERSION` branch, before `pruneCompletedOrders`; guard uses `SCHEMA_VERSION`, no literal. `validate`: the `isValid(unknownHeld)` line stays after the `EventCalendar.isPurchases` check, next to any new check. Step id stays `106` (32-33b ends at `105 HQ_MOVE`).
4. `grep -n "<<<<<<<\|>>>>>>>"` over the tree: none. `lune run tools/check.luau` PASS, **tests 1700/1700** (1688 on 32-33b + 12). Another count: stop and report both numbers.
5. Commit `Merge origin/wip/CM2-32-33b (<sha>) into wip/CM2-SAVETOLERANT (CM2-SAVETOLERANT)`, push; then the Studio run (smoke + 106) on the merged head.

**Acceptance (added):** step 106 part 4 compares deeply; merged head checks 1700/1700; Studio run on the merged head.
