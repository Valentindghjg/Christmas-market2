# CM2-RC10-FULLFIX3 — Fix the RC10-FINAL full-run findings (106 cascade, 107, 108, 109, 92b)

`planner-high` → `implementer-high`, `cm2-task`. **Branch** `wip/CM2-RC10-FULLFIX3` from `wip/CM2-RC10-FINAL` f4af7056; merge back into `wip/CM2-RC10-FINAL`. Test harness only (Studio test hook + playtest steps); no game code, schema, money or remote change.

## Goal
The RC10-FINAL full run passes in one clean go: a busy save gate can no longer strand the player (the NoActiveSave cascade), and 106-109 and 92b no longer depend on what earlier steps left behind.

## Triage (Studio run on 087c346f; f4af7056 adds only the POLISH A1 tile icon and 4 UiAssets ids)
| # | Finding | Class | Cause (evidence) | On main bc7421c9? |
|---|---|---|---|---|
| 1a | full run: 106 `SaveActionBusy`, then NoActiveSave cascade | real harness bug (Studio hook) | `StudioTestService.lua` `editAndReplay` (618-651): `saveSlots:leave` (not busy-gated) leaves the save, the client's picker starts `Save.List` (holds `_busy[userId]`), then `saveSlots:play` returns `SaveActionBusy` (`SaveSlotPicker.lua:605`) once, with no retry: the player is left without a save. The 106 cleanup `clear` then fails `NoActiveSave` too. Same race already fixed for `Save.*` in `Support/Saves.lua:20-38` (5 retries, 1 s apart) | yes (same hook code) |
| 1b | re-run: 106 `held missing: decor` | test-state leak | 1a's inject wrote the record before `play` failed and `clear` never ran, so Playtest A's stored record kept `unknownHeld.decor.StudioFutureDecor = 2`. The re-run injects 2 more; `SaveTolerance.hold` adds held + live (`SaveTolerance.lua:186-190`, same on main) → 4, check wants 2. Only decor sums; the other parts replace by key, so only "decor" fails. Not SEASON2-c (StudioFutureDecor is not in `DecorShop`/Advent ids either way), not REBIRTH `afterRebirth` (runs on Rebirth.Confirm only) | yes |
| 2 | 108 leaves customers unpaused | test bug | `Season.lua:394` `winterCleanup` calls `pauseCustomers(false)`; the runner wants them paused from 02 to 23 (`RunPlaytest.pauseGuard`). Reproduced in clean smoke+108 | no (SEASON2-c only) |
| 3 | full run: 107 `rebirth sale paid 210, expected 105` | test-state leak (exact source not provable from the log) | 210 = 2 x 105, or price x 3 (an extra x2: Cash Rush, Golden Till or storm). 107 is the only sale step without `withNpcCleanup` and does not check `sales` or the multipliers before step 5; it passed alone. Fix: clean slate before step 5 plus an exact diagnostic, so a repeat names the source | no (REBIRTH only) |
| 4 | full run: 109 `visit failed: NoParking` | test-state leak | `visitForTest` refuses when `freeParking < 1` (`CompanyStateService.lua:1811`); 109 starts without clearing orders/walkers left by earlier steps (cleanup only after the step). Passed alone | no (SEASON2-a only) |
| 5 | 92b "placed 25" | stale PASS text, not a failure | The check is `#ids == 34` (38 with Winter) and every id is placed (failures empty); the PASS detail is a hard-coded "25 decor placed" (`DecorPlace.lua:388`) from DECO3 | yes (same text) |
| 6 | 37 NPC_WALK one snap | known flake | Backlog "Watch: step 37 NPC_WALK snap (flaky)", owner ruling: no fix before the freeze. Confirmed; no change | yes |
| 7 | forced Winter: Firewood Bundle ghost primitive, `[ART] MissingArtAsset Goods/FirewoodBundle` | expected | Winter goods not uploaded (PC-51/52); `WinterEnabled = false`, so live is never Winter (`MarketSeason.active` needs readiness; only the Studio `force` flips). Christmas unaffected: `MarketGoods.choose` = `TreeArt.choose` outside Winter (headless `MarketGoods_Test` "Christmas equals today"). Moves to CM2-SEASON2-c2 | n/a |

## Implementer tier
Tier: M. Reason: harness only, but a save-replay retry in a server-side Studio hook plus five step changes across files; no game code, save schema, money or remote change.

## Skill checks
- tooling: Rojo + this repo are the source of truth; `lune run tools/check.luau` green; no Studio-only edits.
- luau-core: `--!strict` clean; reuse `ctx` helpers (`call`, `check`, `snap`, `invoke`, `playSave`, `resetCustomers`); no new hook commands.
- Steps restore every global they change (pause state, storm, boosts) to the value read at their start, also on failure (pcall).
- Tests measure deltas inside the step, never absolute state of R's persisted save.
- The hook stays Studio-only (installed only under `RunService:IsStudio()`); no change to `SaveSlotService` itself.

## Files
| File | Change |
|---|---|
| `src/server/Services/StudioTestService.lua` | `editAndReplay` busy retry; `saveTolerance inject` resets `unknownHeld` |
| `tests/studio/Playtest/Steps/SaveTolerant.lua` | 106 cleanup recovers a stranded player |
| `tests/studio/Playtest/Steps/Season.lua` | 108 restores the pause state; 109 clean start |
| `tests/studio/Playtest/Steps/Rebirth.lua` | 107 clean slate and diagnostics before step 5 |
| `tests/studio/Playtest/Steps/DecorPlace.lua` | 92b PASS text and header |
| `docs/TEST_PLAN.md`, `docs/PROGRESS.md`, `docs/CLAUDE_BACKLOG.md` | rows, entry, Studio queue |

## Steps
1. **Hook busy retry** (`StudioTestService.lua`, inside the install scope above `editAndReplay`): new local
   `local function playRetry(userId: number, saveId: string, options: any?): (boolean, string?)` — calls `saveSlots:play(userId, saveId, options)`; while it returns `false, "SaveActionBusy"` and fewer than 5 retries were made, `task.wait(1)` and call again; returns the last `played, playError`. Comment: "the client's picker lists while the player has no save (same rule as Support/Saves.lua saveActAs)". In `editAndReplay` replace all three `saveSlots:play(...)` calls with `playRetry(...)` (same arguments; the two early-return paths ignore the result as now).
2. **Inject idempotent** (`commands.saveTolerance`, `inject` transform): first line `record.unknownHeld = nil -- a held part of an earlier failed run must not add up (FULLFIX3)`. Update the comment above the command: "inject first drops any stored unknownHeld".
3. **106 cleanup** (`SaveTolerant.lua`, `cleanup`): inside its pcall, before `editAndReturn("clear")`: `if player():GetAttribute("ActiveSaveId") == nil then ctx.playSave(ctx.saveA) end` (add `local playSave = ctx.playSave`). Header last line: "Cleanup always: back on Playtest A when the player has no save, then `clear` ...".
4. **108 pause state** (`Season.lua`): module upvalue `local pausedBefore = true`. In the `addStep("108", ...)` function first line: `pausedBefore = call("customersPaused") == true`. In `winterCleanup` replace `pcall(call, "pauseCustomers", false)` with `pcall(call, "pauseCustomers", pausedBefore)`. Header (5): "customers back to their pause state from before the step".
5. **109 clean start** (`Season.lua`, `seasonFlip` first lines): `ctx.phase("0 reset")` and `ctx.resetCustomers()` (pauses, `npcReset`, expires leftover orders, frees the parking). Header (a): prefix "customers reset (leftover orders expired),".
6. **107 step 5** (`Rebirth.lua`):
   - Before `priceToSell`, add `ctx.phase("5 clean slate")`, `ctx.resetCustomers()`, `call("shopClearBoosts", nil)`, `call("stormNow", { mode = "calm" })`.
   - `sale()` returns `(paid, price, info)`: take `salesBefore = before.sales`; `local orderNumber = visit(R.userId, 8)`; `local after = snap(R.userId)`; `info = string.format("sales +%d, CashX2 %s, storm x%s", after.sales - salesBefore, tostring(after.purchases.boosts.CashX2), tostring(row and row.stormMultiplier))` where `row` is the `invoke("customerOrders", R.userId).orders` entry with that `orderNumber` (nil-safe, as `Season.lua` `sale`). `check(after.sales - salesBefore == 1, "extra sale during the rebirth sale: " .. info)`.
   - First sale: `check(snap(R.userId).purchases.boosts.CashX2 == 0, "Cash Rush live before the rebirth sale")` before calling `sale()`; both paid checks append `" (" .. info .. ")"` to their message.
   - Header (5): "after `resetCustomers`, `shopClearBoosts`, storm calm; exactly one sale each".
7. **92b text** (`DecorPlace.lua`): PASS detail `string.format("%d decor placed at yaw 0 in the back area: ...", #ids)` (keep the rest); header line 14 "all 25 ids placed" → "all ids placed (34; 38 with Winter)".
8. **Docs**: TEST_PLAN rows 106 (inject drops held; cleanup re-plays A), 107 (clean slate, one sale each), 108 (pause state restored), 109 (reset first), 92b (count in the detail). PROGRESS entry with the triage table (short) and "Studio pending". Backlog "Studio-Test ausstehend": the RC10-FINAL entry names this plan and the run below.

## Tests (headless)
None added (playtest step bodies and the hook's save replay are Studio-only). Count unchanged: **1826/1826** (measured on f4af7056).

## Playtest (Studio, playtester)
Precondition: the base chat keeps the owner off Studio and Team Create for the whole run (no edits, no second client). Rojo synced to the fixed head; record the SHA.
1. Smoke (cleans up the leftovers of the interrupted run): all PASS.
2. **Full run** on the fixed head: expected `fail=0`. Watch: no `SaveActionBusy` FAIL, 106 PASS ("held kept ..."), 107 PASS (detail "x1.5", "+... with Cash Rush"), 108 and 109 PASS, 92b detail "34 decor placed". 37 NPC_WALK: one snap counts as the known flake only if `only 37` then passes 3/3; record it, no fix.
3. If 107 still fails, its message now carries `sales +n, CashX2, storm` — record it verbatim; it is a new finding for the planner (do not retry blindly).
4. Then the rest of the RC10-FINAL order (backlog line "Single Studio target"): 109 alone, 108, `only 51c 105 112`, POLISH and Winter phone checks.

## Acceptance
- `lune run tools/check.luau` PASS 1826/1826.
- Steps 1-8 exactly; under `src/` only `StudioTestService.lua` changes.
- Studio full run `fail=0` (37 handled as above), recorded in PROGRESS; until then "Studio-Test ausstehend".

## Out of scope
SaveSlotService gate changes; Winter goods art and `WinterEnabled` (CM2-SEASON2-c2, PC-51/52); the step 37 flake.

## Amendment 1 (2026-12-06): full run on 82252827, RC10 gate note (docs only, no code)
**Result:** `SUMMARY mode=full steps=127 pass=126 fail=1`; only `FAIL 109 SEASON_FLIP | visit failed: NoParking`. `smoke + only 109` PASS ("sale $70 both seasons, 3 goods labelled"). `[ART] MissingArtAsset Goods/FirewoodBundle` before it is expected (Winter art not uploaded).

**Cause (order leak, test state, not a game bug):** steps run in install order (`RunPlaytest.lua` 383-408: Netting before Season). `Netting.lua:675` `electricCleanup` (steps 94 and 94b) sets R's `parkingTier = 1`; LotManager restores its own remembered tier, so R reaches 109 with **1 parking space**. `resetCustomers` frees orders and claims but not the tier. 109's Christmas `sale()` leaves its order waiting at the car (no load), so for the Winter `sale()` `CustomerOrderService.freeParking` = 1 - 1 = 0 and `visitForTest` (`CompanyStateService.lua:1811`) returns `NoParking`, which is correct game behaviour for a full lot. A standalone 109 runs on the saved tier (> 1) and passes. Precedent: `Rebirth.lua:196` sets `parkingTier = 4` before its sales for the same reason.

**Fix: deferred** (base-chat gate ruling 2026-12-06): follow-up **CM2-109PARK** (backlog 48c3, index row 15a), required green before CM2-SEASON2-c2 sets `WinterEnabled` (before 2026-12-26). No change in this plan; headless count stays **1829/1829**.

**Winter is verifiably off in the live build (gate condition b), existing evidence, no new test:**
| Claim | Evidence |
|---|---|
| Config ships Winter off | `GameConfig.lua:1667` `WinterEnabled = false`; headless `MarketSeason_Test` "config ships Winter off" (`tests/studio/Cases/MarketSeason_Test.lua:51-53`) |
| Server reads the gate | `main.server.lua:144` `ready = config.MarketSeason.WinterEnabled == true and missing == nil`, passed to `MarketSeason.active` |
| No flip on/after 2026-12-26 when not ready | headless "active waits for readiness": `active(WINTER_AT = 1798243200, false) == "Christmas"` (`MarketSeason_Test.lua:38-39`) |
| Only Studio can force | `setMarketSeasonForce` is exposed only inside `if RunService:IsStudio()` (`main.server.lua` ~2097-2116) |
These run in `tests/headless/run.luau` (part of the 1829).

**RC10 gate ruling (base chat 2026-12-06):** 126/127 @ 82252827 is accepted when (a) 109 passes alone and its only failure is this order effect, (b) above, (c) the console is otherwise clean, (d) F1-F6 (POLISH Amendment 2) pass S1-S8 plus a smoke run on the final SHA. No further full run before RC10.
