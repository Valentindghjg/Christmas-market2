# CM2-VIPID — ship the VipGuest product ID; keep the Studio run free of live VIP offers

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
`ShopConfig.CREATED_IDS.VipGuest = 3739643915` (owner's product, 5 Robux, "VIP Guest", PC-39) ships in RC10, and the Studio full run is 112/112 again.

## Source of truth
- DECISION_LOG 2026-12-03 (CM2-VIP: first offer 20 s after tutorial Done, then every 10 min; hidden while the ID is 0) and 2026-12-04 (CM2-VIP rulings; CM2-PRICES goes after CM2-VIPID).
- `docs/plans/CM2-VIP.md` Amendment 2 point 2: "The product id stays 0, so the live loop spawns no offers during the step." This assumption is what broke.

## Diagnosis (cause found, evidence from code)
Verdict: **test assumption, not a purchase bug.** No server grant change.

| Evidence | Where |
|---|---|
| `productReady()` is `ShopConfig.byKey("VipGuest").id > 0`; it gates only `_offer` (step 3, the unpaid offer schedule). With ID 0 the live loop never spawned offers in Studio; with the real ID it does. | `main.server.lua` 304-307, `VipGuestService._offer` 83-106 |
| The live loop `vip:tick()` runs every `VipGuest.TickSeconds` (1 s) for every live company, independent of `pauseCustomers`. | `main.server.lua` 1346-1350 |
| Step 102: `vipReset` clears the runtime; the next tick sets `nextOfferAt = now + 20` (os.clock). The adopted hook VIP holds `active`, so no offer while he waits. After he buys in (b), `_clearDone` clears `active`; `nextOfferAt` (≈20 s after the step start) has passed, so the live loop spawns a real unpaid **Offer** VIP. Leaving paid VIP + new offer = 2 avatars with `VipGuest` → (c) fails "a new VIP avatar appeared after the replayed grant". Reproduces with `only={"102"}`. | `Steps/Shop.lua` 399-429 |
| The replay itself is idempotent: `check` errors on the first failure (`Support/Base.lua` 43), and in (c) `again == "PurchaseGranted"`, `pending == 0` and cash unchanged all passed before the avatar check. `onApplied` (which calls `vip:wake`) runs only when `grantPurchase` returns `applied` (receipt not yet in the save). | `MonetizationService.lua` 245-247 |
| Cascades: the same live schedule spawns offers on every loaded company 20 s after any `vipReset`/runtime forget and every 600 s after each offer, so an Offer VIP stands in `VipWaiting` (90 s) when NPC_WALK (37) checks `Plot_01.Customers` and when LEAK_CHECK counts live walkers ("visit:138 Plot_01 VipWaiting"). | `VipGuestService` 83-106 |

Production behaviour is as the owner decided (offers after the tutorial, every 10 min); it is not changed. The fix is a Studio-only switch that holds the offer schedule off for the whole playtest run, the same pattern as `stormNow calm/auto`.

## Implementer tier
Tier: L. Reason: purchase path (VIP product goes live) and a bug whose cause was unknown at task start; the diagnosis above is now settled.

## Skill checks
- monetization: value only from the receipt grant; a replayed receipt grants nothing (receipt ID in the save); no change to `processReceipt`, `grantPurchase` or `onApplied`.
- monetization: no product created, enabled or prompted by engineering; step 53 still sees `shopPrompts` = 0.
- security: the new hook command lives only in `StudioTestService` (installed only under `RunService:IsStudio()`); no new remote, no production toggle.
- npc-ai: paid VIPs (step 2, `_servePending`) are never suppressed, so a pending receipt is still served while offers are off.
- luau-core: `--!strict` kept; the switch is headless-testable through the existing harness.
- collaboration-mode: claim no Studio result not run.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/ShopConfig.lua` | Change (already in tree) | `CREATED_IDS.VipGuest = 3739643915` — keep as is |
| `src/server/Services/VipGuestService.lua` | Change | offer switch for tests |
| `src/server/Services/StudioTestService.lua` | Change | hook command `vipOffers` |
| `tests/studio/Playtest/Support/Fixtures.lua` | Change | PREFLIGHT off, CLEANUP auto |
| `tests/studio/Playtest/Steps/Shop.lua` | Change | header comment only (plus the test edits already in tree) |
| `tests/studio/Cases/VipGuestService_Test.lua` | Change | 2 new tests |
| `tests/studio/Cases/ShopConfig_Test.lua`, `MonetizationService_Test.lua` | Change (already in tree) | keep as is |

Do not touch `docs/PROGRESS.md`, `docs/CLAUDE_BACKLOG.md`, `docs/BACKLOG_INDEX.md` (the reviewer records evidence there). Leave the other uncommitted UI files (`UiKit`, `UiTheme`, `UiAssets`, `EventShopPanel`, `CommunityPopup`, `WorldLabels`, `uploads.json`, their tests) out of this task's commit.

## Data and config
No config or schema change. `GameConfig.VipGuest` stays (`Enabled = true`, `FirstDelaySeconds = 20`, `IntervalSeconds = 600`, `WaitSeconds = 90`, `PaidRetrySeconds = 30`).

## Steps
1. **VipGuestService** (`src/server/Services/VipGuestService.lua`):
   - In `VipGuestService.new`: `self._offersOn = true`.
   - New method after `resetForTest`, with the comment `-- Studio test instrument only (CM2-VIPID): false holds the offer schedule (step 3) off; paid VIPs are still served.`:
     `function VipGuestService:setOffersForTest(on: boolean)` → `self._offersOn = on == true`.
   - In `_offer`, first line of the body: `if not self._offersOn then return end` (before `productReady`, so `nextOfferAt` is not touched while off; on re-enable the first offer comes `FirstDelaySeconds` later, or at once if an older `nextOfferAt` has passed).
   - Add one line to the header comment, after line 11: `-- Studio runs hold offers off (setOffersForTest, CM2-VIPID).`
2. **StudioTestService** (`src/server/Services/StudioTestService.lua`), new command after `vipReset` (before `vipTick`):
   ```lua
   -- CM2-VIPID: "off" holds the live VIP offer schedule off for the run (the real product ID makes
   -- it live); "auto" restores it. Paid VIPs from receipts are unaffected.
   function commands.vipOffers(arg)
       if type(arg) ~= "table" or (arg.mode ~= "off" and arg.mode ~= "auto") then
           return failure("BadArgument")
       end
       vip:setOffersForTest(arg.mode == "auto")
       return success({ mode = arg.mode })
   end
   ```
3. **Fixtures** (`tests/studio/Playtest/Support/Fixtures.lua`):
   - `shadowJoin(lotWorker)` (line 70): first statement, before `call("shadowJoin", nil)`: `call("vipOffers", { mode = "off" })` with the comment `-- CM2-VIPID: no live VIP offer walks onto a lot during the run (step 102 spawns its own).` Reason for this place: every mode runs `shadowJoin` first (full: Core `02`; soak: Soak `01`), and full-mode `22 LEAK_CHECK` depends only on `02`, not on PREFLIGHT, so `only={"22"}` is covered too. An offer that spawned before the run is removed by PREFLIGHT's `npcReset`, or (without PREFLIGHT) walks out after 90 s inside LEAK_CHECK's wait.
   - `cleanup()`: after the `stormNow auto` attempt: `attempt("vipOffers auto", function() call("vipOffers", { mode = "auto" }) end)`.
   - Header comment (lines 27-28): append `CM2-VIPID: shadowJoin sets vipOffers off, CLEANUP auto.`
4. **Steps/Shop.lua**: in the header comment block for `102 VIP_GUEST`, change `(needs 03, customers paused,` to `(needs 03, customers paused, live VIP offers off since shadowJoin,`. No logic change; the step assertions stay exactly as they are (they are correct once no live offer interferes).
5. Run `lune run tools/check.luau`; StyLua/selene clean.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `VipGuestService_Test.lua` | `offers stay off while setOffersForTest(false)` | harness, `status.tutorialDone = true`, `ready = true`; `service:setOffersForTest(false)`; `run(h, Vip.FirstDelaySeconds + Vip.IntervalSeconds + 10)` → `#h.spawns == 0`, `#h.notices == 0`; `setOffersForTest(true)`; `run(h, Vip.FirstDelaySeconds)` → `#h.spawns == 0` (first pass sets `nextOfferAt`); `run(h, 1)` → `#h.spawns == 1`, `h.spawns[1].paid == false` |
| `VipGuestService_Test.lua` | `a pending VIP is served while offers are off` | harness, `tutorialDone = true`; `setOffersForTest(false)`; `status.pending = 1`; `run(h, 1)` → `#h.spawns == 1`, `h.spawns[1].paid == true`, `stateForTest(A).active.kind == "Paid"` |

Expected: `1545/1545` (1543 now + 2). The ShopConfig/Monetization test edits already in tree stay as they are.

## Playtest (Studio, via playtester)
Studio playtest now (purchases + world wiring). Each `only` run includes its dependencies, so `shadowJoin` (step 02) sets `vipOffers off` first.
1. Full mode `only={"102"}` → PASS; detail `x<P> vip=<delta> art=<Art|Primitive> walk=<s>`. Read back after it: no `Customer_` with `VipGuest` left on R's plot.
2. Full mode `only={"37"}` (NPC_WALK) → PASS.
3. Full mode `only={"22"}` (LEAK_CHECK) → PASS; 0 walking customers alive.
4. Full run → 112/112. If any other step fails, report its message verbatim; do not rerun more than once.
5. Manual, owner-safe: no real purchase. Step 53 reports `13 live (Buy/Owned), 15 ComingSoon ... 0 prompts`.

## Acceptance
- `lune run tools/check.luau`: stylua, selene, headless `1545/1545`, rojo build — all PASS.
- Studio: 102, 37, LEAK_CHECK each PASS alone; full run 112/112.
- No change to `MonetizationService`, `CompanyStateService.grantPurchase`, `PurchaseLedgerService` or any remote; `git diff` on those files is empty.
- `ShopConfig.CREATED_IDS.VipGuest == 3739643915`.

## Freeze and fallback
- Freeze risk: **low.** Cause is identified in code; the fix is test-only plus a 3-line Studio instrument; production paths are untouched. One implementer pass, one Studio session (~3 short runs + one full run).
- Decision rule: if the full run is not 112/112 with 102, 37 and LEAK_CHECK green by the RC10 freeze (**Sun 2026-12-06 ~12:00 CET**; aim for the Sat 2026-12-05 12:00 risky-work cutoff), revert only the ID: `CREATED_IDS.VipGuest = 0`, step 53 back to `12 live / 16 ComingSoon`, MonetizationService_Test/ShopConfig_Test back to ID 0, and ship RC10 with the product hidden as today. The `vipOffers` switch may stay either way (harmless with ID 0).
- CM2-PRICES starts only after this task is committed (both edit `ShopConfig.lua`).

## Out of scope
- Changing the production offer schedule, timings or the `pauseCustomers` semantics.
- Any real test purchase (stays the owner's manual PC-10 check).
- The other uncommitted UI changes in the working tree.

## Verification (2026-12-05, reviewer; Studio place 92354134900807, playtester)
- Combined run of steps 102, 37 and 22: `SUMMARY mode=smoke steps=15 pass=15 fail=0 result=PASS`; `PASS 102 VIP_GUEST / x1 vip=700 art=Art walk=5.2`. Steps 22 and 37 PASS singly.
- Full run, aborted at the owner's request after step 101: every step PASS up to it (01 UNIT_RUNNER 1531/1531, 37, 53 SHOP_GUARD "13 live (Buy/Owned), 15 ComingSoon, prompts refused, absent buyer NotProcessedYet, 0 prompts", 102 VIP_GUEST); no FAIL. Step 103 still waited (>= 150 s) when the server datamodel became unreachable during the abort; it is not a VIPID step. The full 112/112 run is covered by the CM2-RC10 full run, which should watch step 103 (owner speed decision 2026-12-05: no separate full run per task before the freeze).
- Test-isolation note: step 102 run entirely alone failed once with `vipSpawn failed: NoStock` (no earlier step stocked the plot); the combined and full runs pass.
- Headless `lune run tools/check.luau` on `main` after the merge: PASS, tests 1545/1545.
