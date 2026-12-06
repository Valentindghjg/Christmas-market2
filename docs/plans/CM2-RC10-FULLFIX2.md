# CM2-RC10-FULLFIX2 — Fix the 3 failures of the cut REBIRTH full run

`planner-high` → `implementer`, `cm2-task`. **Branch** `wip/CM2-RC10-FULLFIX2` from `main` bc7421c9; merge to `main`, then merge `main` into `wip/CM2-REBIRTH` (no overlap: REBIRTH touches only `RunPlaytest.lua` and `Steps/Rebirth.lua` under `tests/studio/Playtest`). Test-only.

## Goal
51c, 72 and 105 pass on any "Playtest A" state; the schema-33 full run can gate the release.

## Triage (run at dee0048e: 98 steps ran, 95 passed, cut at 90 by a PC shutdown)
| Step | Class | Cause (evidence) | On main? |
|---|---|---|---|
| 72 | stale expectation | `Events.lua:155` wants `ready == false`; ROBUXID c824082b gave the 3 event trees IDs, `ShopConfig.lua:150` sets `ready = id > 0`, `CompanyEvents.lua:82` sends `ready = true`. ROBUXID updated `Steps/Shop.lua`, not `Events.lua` | yes |
| 51c | test state | `Shop.lua:252,262` want crate DecorToyTrain `== 1` absolutely. Step 112 (SHOPAPPEAL-c b297c169, `SocialToast.lua:64`) grants DecorToyTrain to R each run and only calls `decorClear`, which keeps the crate (`StudioTestService.lua:2214`); hand hook tests add more. 5 = 1 + 4 left over | yes |
| 105 | test state | Input has `decor = {}`, so a lot tree hits the moved HQ group. `freeSlot` (`Support/Base.lua:639`) fills SLOTS in order: slot 8 (-28, 8) hits Checkout3 at V0, slots 10/11 (11.5|18.5, 6) hit V0 and V90. 8+ leftover trees on R's lot block V0. Geometry as at c62c559 (105 passed); REBIRTH does not touch R's lot | yes |
| 90 | none | Cut mid-`rejoin` (hook timeout 180 s) by the shutdown; `Steps/Goals.lua` unchanged by REBIRTH; 90 ran before `Steps/Rebirth` (install order) | n/a |

## Implementer tier
Tier: S. Reason: playtest step expectations only; no game code, save, money or remote change.

## Skill checks
- tooling: Rojo + this repo are the source of truth; no Studio-only edits. `lune run tools/check.luau` green.
- luau-core: `--!strict` clean; reuse `ctx` helpers (`act`, `actOk`, `call`, `check`, `snap`), no new hook commands.
- Tests measure deltas against a snapshot taken in the step, never absolute counts of R's persisted save.

## Files
`tests/studio/Playtest/Steps/` Events.lua, Shop.lua, SocialToast.lua, HqMove.lua; `docs/TEST_PLAN.md`, `docs/PROGRESS.md`.

## Steps
1. **Events.lua 72**: line 155 `row.ready == false` → `row.ready == true`; header line 11 "3 Robux items not ready" → "3 Robux items ready (CM2-ROBUXID)".
2. **Shop.lua 51c** (`premiumStep`): after `before`, `local crateBefore = before.decorInventory[PREMIUM_ID] or 0`. Both crate checks (after the grant, after the replay) compare with `crateBefore + 1`, message `string.format("crate %s %s, expected %d", PREMIUM_ID, tostring(n), crateBefore + 1)` (append " after the replay" on the second). Header line 16: "crate DecorToyTrain 1" → "crate DecorToyTrain +1"; "leaves the crate at 1" → "leaves it at +1".
3. **SocialToast.lua 112**: module upvalue `local toyTrainBefore: number? = nil`. In `toastStep` before the `shopReceipt`: `toyTrainBefore = snap(R.userId).decorInventory.DecorToyTrain or 0` (add `local snap = ctx.snap`). In the `addStep` wrapper after `decorClear`: `if toyTrainBefore ~= nil then pcall(call, "decorCrate", { userId = R.userId, itemId = "DecorToyTrain", count = toyTrainBefore }) end; toyTrainBefore = nil`. Header (5): "`decorCrate` DecorToyTrain back to its count before (also on failure)".
4. **HqMove.lua 105** (`body`, step 1): new local `function storeBlockers(): number` — for each `snap(R.userId).placements` entry with number `x`/`z`, input `{ lotExpansion = snapshot.progression.lotExpansion, trees = {{ x, z, sizeId }}, breakArea = nil, decor = {} }`; if `HqMove.checkInput(input, V0)` or `(input, V90)` returns `false, "TooClose"`, `act(R.userId, "Stock.Store", { placementId = p.placementId })` must be ok, else FAIL `string.format("105 setup: store %s at %s,%s: %s", id, x, z, codeOf(r))`; `task.wait(11)` after every 8th store (rate window, as `RowFill.lua`); returns the count. Call it after `decorClear` and again after `ensureDouglas(1)`, then on a fresh `snap` at least one placement with `ctx.SPECIES`, `ctx.SIZE` and not `reserved` (else FAIL "105 setup: no Medium Douglas Fir left clear of V0/V90"). The existing V0/V90 check stays; on failure it names the first blocking placement: "V0/V90 blocked: <code> by <placementId>@<x>,<z>" (none: as now). `ctx.phase("1 store blockers")`. The PASS detail appends `, stored <n>`. Header line 7: add "trees that hit V0/V90 go back to receiving (`Stock.Store`)".
5. **Docs**: TEST_PLAN step 72 row "Robux rows ready (CM2-ROBUXID)"; 51c "crate +1"; 105 the store pass; 112 the crate restore. PROGRESS entry with this triage table (short) and "Studio pending".

## Tests (headless)
None added; Playtest step bodies are Studio-only. Counts: `main` **1755/1755** (measured at bc7421c9); after the merge into REBIRTH **1788/1788**.

## Playtest (Studio, via playtester, when Studio is back)
Release gate for schema 33: the **full run** on the merged REBIRTH head (not a partial run: 107, Exploit 74-77, 22 and 23 never ran, and 3 steps changed).
0. Preflight: the cut run never reached `23 CLEANUP`, so run smoke first (its 23 removes the shadow, unpauses, deletes B/B2/C/Duo/T/T2/Far); steps 24, 65, 71, 82, 107 delete their own leftovers at start. Log R's `placementCount` and crate DecorToyTrain.
1. Full run; expected all PASS incl. 51c ("crate +1"), 72 (3 Robux rows ready), 105 (detail "stored <n>"), 90 GOAL_LADDER, 107 REBIRTH, 112.
2. Then `only 51c 105 112` once more on the same save: all PASS, crate DecorToyTrain unchanged by 112.
3. If 90 fails again at `rejoin`, it is a new finding: capture the server log around the hook call and triage separately.

## Acceptance
- `lune run tools/check.luau` PASS: 1755/1755 on the branch; 1788/1788 after merging main into `wip/CM2-REBIRTH`.
- Steps 1-4 exactly; no change under `src/`.
- Studio: as above, recorded in PROGRESS; until then "Studio-Test ausstehend".

## Out of scope
Wiping R's lot or crate at preflight; new hook commands; REBIRTH plan changes.
