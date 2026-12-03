# Progress archive: CM2-PEDS, CM2-NET4FIX (2026-12-03)

## 2026-12-03 CM2-PEDS Passers-by on the village sidewalks (tier M, plan `docs/plans/CM2-PEDS.md`; code `fb62ca2`)
- 4 static template rigs built once by the server (`PassersbyTemplates`); each client clones and animates 6 walkers (3 at quality 1-3) on 9 fixed polylines (S1-S4, N1-N4, Square), speed 6, one Heartbeat, no pathfinding, no collisions, no remote, no economy effect; DECISION_LOG "CM2-PEDS rulings" records the deviation from "no server NPCs".
- Check: `CHECK PASS stylua=ok selene=ok tests=1261/1261 rojo=ok` (reviewer rerun; 1253 + 8); ui_scan 0 (implementer).
- Studio (playtester): smoke + step 95 `steps=14 pass=14` ("templates ok"); client at Automatic: 6 walkers, all on a sidewalk or the square; soak `steps=8 pass=8`, 03a min 59.0 / mean 59.8 FPS (RC soak 58.2), server worst 3.1 ms (gate 16).
- Full run `steps=101`, 100 PASS, 1 FAIL: step 94 NET_ELECTRIC ("first cycle took 9.5 s"), a CM2-NET4 game bug (netting advances only every 5 s) plus a step measurement flaw, not PEDS; fix filed as CM2-NET4FIX (plan `docs/plans/CM2-NET4.md` Amendment 2), first in the pick order.
- Studio not run: client counts at quality 2 and 10 BLOCKED (`SavedQualityLevel` not settable via the MCP) and the road screenshot BLOCKED; queued in "Studio-Test ausstehend"; phone with PC-14.
- Docs: TEST_PLAN row + step 95, TECHNICAL_ARCHITECTURE line, DECISION_LOG R1-R3, backlog PEDS ticked, CM2-NET4FIX filed, queue and index updated.

## 2026-12-03 CM2-NET4FIX Electric netting advances on its own (tier L, plan `docs/plans/CM2-NET4.md` Amendments 2 and 3; code `562232d`)
- `GameConfig.Netting.AdvanceIntervalSeconds = 1`; `advanceElectricAll` on its own "electric netting" timer touches only saves with queued/netting orders, no yield, inside the per-company critical section; the 5-s orders pass keeps its idempotent `advance`.
- Amendment 3: the SupplierOutOfStock cascade came from a stale saved `refreshAt` under the Studio test clock (not a game bug); Studio-only `supplierRestock` / `restockSupplierForTest` (inert live) replace the `advance(refreshIn)` workaround; step 94 checks the exact server cycle (`rackOutAt - cycleStart`) and a wall-clock window.
- Check: `CHECK PASS stylua=ok selene=ok tests=1263/1263 rojo=ok` (reviewer rerun; plan expected 1263); ui_scan 0 (implementer).
- Studio (playtester): `only={"94"}` PASS twice ("4 trees netted in turn, bonus $17 with 5 stars"); full run `steps=101 pass=101 fail=0`, 1447 s; soak `steps=8 pass=8`; no RateLimited or SupplierOutOfStock.
- Docs: backlog NET4FIX ticked, PEDS acceptance (c) noted as met, index row removed and renumbered.
