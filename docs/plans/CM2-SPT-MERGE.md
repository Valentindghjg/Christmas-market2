# CM2-SPT-MERGE — merge V2-SPT, FIRSMALL-B and EVENTROBUX to `main` with every unconfirmed Robux ID at 0

Written by `planner-high` (2026-12-05); implemented by `implementer-opus`; reviewed and merged by `reviewer`; pipeline `cm2-task`.
Rule: all decided; anything missing → stop and report.
Branch: `wip/CM2-SPT-EVENT` @ 79e2c75 (= `wip/CM2-V2-SPT` a048d2d + FIRSMALL-B d68bd33 + EVENTROBUX + `main` 350c2a2). Headless at 79e2c75: 1642/1642.

## Goal
`main` gets the special-tree and event-item code paths, the FrostcrownFir/HollyberrySpruce models and the event decor pack logic, with every product the owner has not confirmed in the dispatcher chat at ID 0 ("Coming soon", nothing sold). Step 51s no longer depends on how many trees step 03/07/19 left on R's lot.

## Source of truth
- Backlog Launch order item 3, "Ruling for steps (2) and (3)" (base chat 2026-12-05): IDs of `TreeFrostcrown`, `TreeHollyberry` and the 4 event products reach `main` only after the owner confirms them directly in the dispatcher chat; until then the tasks merge with those IDs at 0.
- Plans `docs/plans/CM2-V2-SPT.md` (R4: a special is an exact match, Interest 1), `CM2-EVENTROBUX.md`, `CM2-FIRSMALL-B.md`.
- Studio at 79e2c75 (dispatcher): smoke, 51, 51r, 51c, 52, 53 (24 live / 4 Coming soon), 51e (runner and the manual DecorFull path), 64 PASS; 51s FAIL once ("FrostcrownFir not sold within 6 visits", 7 lot placements after 19 REJOIN), PASS on the re-run (sold 1740 x2).

## Ruling on 51s (cause found, test fix, no game bug)
`visit {R, 8}` (`CompanyStateService:visitForTest`) is deterministic: customer number 8, roll 0 (every candidate converts). `CustomerSelection.choose` takes the highest `Demand.score` among affordable unreserved trees, ties to the first sorted placement ID. Variety and stock factors multiply every candidate alike, so the ranking is fixed for the whole loop. The special scores like an exact match (V2-SPT R4) at its typical price; a Douglas Medium (customer 8's exact preference at HQ 1) at or below typical scores the same or higher. Each visit sells exactly one tree (the sold placement leaves the lot). So the special sells on visit k+1, where k = trees ranked above it, which can reach the number of other trees on the lot. After smoke + 19 REJOIN the lot held 7 trees, more than the window of 6. The re-run had fewer trees ranked above it. This is the designed choice (R4: "like an exact match", not "always first"), so the game stays as it is. Fix: the window becomes the lot's tree count after the special is placed; each visit already fails the step if it sells nothing (`call` checks `ok`).

## Implementer tier
Tier: L. Reason: product IDs and purchase readiness (paid path), a merge of three money/receipt tasks into `main`.

## Skill checks
- monetization: an ID 0 product is never prompted (`ComingSoon`), and `ready` follows `id > 0` for SpecialTrees/PremiumDecor/Event. The receipt path stays unchanged and tested headless and in 51s/51e via `shopReceipt`.
- monetization: no product is created, enabled or changed in the Creator Hub. No ID enters code without the owner's direct confirmation.
- tooling: `lune run tools/check.luau` passes on the branch after the main merge and on `main` after the merge. Gates read the printed counts, not exit codes.
- collaboration: a merge to `main` is high risk. It needs the Studio evidence below before the push, and a failure stops the push.

## Files
| File | Change | Purpose |
|---|---|---|
| `src/shared/ShopConfig.lua` | Change | drop the two special tree IDs |
| `tests/studio/Cases/ShopConfig_Test.lua` | Change | IDS list and ready rule |
| `tests/studio/Cases/ShopView_Test.lua` | Change | tabs, soon count |
| `tests/studio/Cases/OfferRotation_Test.lua` | Change | expected candidates |
| `tests/studio/Cases/MonetizationService_Test.lua` | Change | comment only |
| `tests/studio/Playtest/Steps/Shop.lua` | Change | step 53 counts, 51s window, header comments |
| `docs/RELEASE_CHECKLIST.md`, `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md`, `docs/PROGRESS.md` | Change | records |
| `docs/CLAUDE_BACKLOG.md`, `docs/BACKLOG_INDEX.md` | Change (reviewer, at the merge) | ticks |

## Steps
1. **`ShopConfig.lua`**: delete the two lines `TreeFrostcrown = 3740076988, -- CM2-V2-SPT-ID` and `TreeHollyberry = 3740077120, -- CM2-V2-SPT-ID` from `CREATED_IDS`. Replace them, at the same place, with the comment line `-- TreeFrostcrown, TreeHollyberry and the event products: ID 0 until the owner confirms them (CM2-ROBUXID).` Do not write the numbers anywhere in `src/` or `tests/`.
2. **`ShopConfig_Test.lua`**:
   - In the test "carries the created IDs …" delete the two `TreeFrostcrown`/`TreeHollyberry` lines from `IDS`.
   - In "marks only products with a working effect as ready" the expression becomes `index <= 12 or product.key == "VipGuest" or product.category == "PremiumDecor"`. Drop the trailing comment `-- 13, 14: special trees (CM2-V2-SPT-ID)`.
3. **`ShopView_Test.lua`**:
   - Both tab strings become `"Starter,Passes,Cash,Boosts,PremiumDecor,Soon"`; `ShopView.tabs` lists a category only with a ready product.
   - `#soon` 4 → 6, with the comment `-- CM2-DECORECON-ID: the 9 premium decor are ready; special trees and event products ID 0 (CM2-SPT-MERGE)`.
   - `soon[1].key` → `"TreeFrostcrown"`; `#sections[#sections].items` 4 → 6.
4. **`OfferRotation_Test.lua`**: delete `"TreeFrostcrown",` and `"TreeHollyberry",` from `expected`. The fake-product count uses `#expected` and needs no change.
5. **`MonetizationService_Test.lua`**: the comment `-- CM2-V2-SPT-ID: the shipped special trees are ready with their IDs; here they start not ready` becomes `-- The shipped special trees have ID 0 until CM2-ROBUXID; here they get test IDs and start not ready`. The code stays.
6. **`Steps/Shop.lua`, step 53**:
   - In `guardStep`: `check(live == 22 and soon == 6, string.format("%d live and %d ComingSoon, expected 22 and 6", live, soon))`.
   - The return string becomes `"22 live (Buy/Owned), 6 ComingSoon, prompts refused, absent buyer NotProcessedYet, 0 prompts"`.
   - Header comment (lines 27-29): "the 22 products with an ID are `Buy` or `Owned`, the other 6 `ComingSoon` (CM2-VIPID: VipGuest has its PC-39 ID; CM2-DECORECON-ID: the 9 premium decor their PC-44 IDs; the 2 special trees and 4 event products stay ID 0 until CM2-ROBUXID)".
7. **`Steps/Shop.lua`, step 51s**:
   - Keep `PROBE_KEY = "EventTreeCandlelight"`, so the probe still holds after CM2-ROBUXID. Its comment (line ~745) becomes `-- The ComingSoon probe uses an event product; it keeps ID 0 until CM2-ROBUXID.`
   - Header line 50 "(still ID 0; TreeFrostcrown has its ID since CM2-V2-SPT-ID)" becomes "(ID 0)".
   - Delete the constant `SPECIAL_VISITS`.
   - In `specialStep`, directly after `actOk(R.userId, "Stock.Place", payload)`, insert:
     ```lua
     -- CM2-SPT-MERGE: every visit sells exactly one tree, and the special ranks like an exact match (V2-SPT R4),
     -- so it sells within as many visits as there are trees on the lot.
     local window = snap(R.userId).placementCount
     check(type(window) == "number" and window >= 1, "placementCount missing after placing the special tree")
     ```
   - The loop becomes `for visitIndex = 1, window do`. On the special's sale it also sets `soldOn = visitIndex` (declare `local soldOn = 0` next to `sold`).
   - The miss check becomes `check(sold ~= nil, string.format("%s not sold within %d visits (%d trees on the lot)", SPECIAL, window, window))`.
   - Return `string.format("%s locked, ComingSoon, granted once (+149), ordered -80, sold %d x%d on visit %d of %d", SPECIAL, sold.salePrice, delta // sold.salePrice, soldOn, window)`.
   - Update the header text "up to 6 `visit 8`" to "up to one `visit 8` per tree on R's lot (the lot's `placementCount` after placing the special)".
8. **Docs** (implementer):
   - `RELEASE_CHECKLIST.md` rows 111-112, status column: `angelegt, ID 3740076988; nicht im Code bis zum Owner-OK im Dispatcher-Chat (CM2-ROBUXID)`. Use 3740077120 for Hollyberry.
   - `TEST_PLAN.md` 51s bullet: append "; the sale window is one visit per tree on R's lot (CM2-SPT-MERGE)".
   - `DECISION_LOG.md`: new entry `2026-12-05 CM2-SPT-MERGE: unconfirmed Robux IDs stay 0 on main`. It records:
     - the ruling applied; the IDs are kept only in the backlog entry CM2-ROBUXID.
     - the 51s cause and the window fix (no balance change).
     - the live revert rule: Launch order item 3, and CM2-SAVETOLERANT.
   - `PROGRESS.md`: the entry (step 10).
9. `lune run tools/check.luau` on the branch: expect `tests=1642/1642` (no test added or removed). Commit (reviewer): `fix: special tree IDs 0 until owner OK, step 51s sale window per lot tree (CM2-SPT-MERGE)`. Push `wip/CM2-SPT-EVENT`.
10. **Bring `main` in**: `git fetch` and `git merge origin/main` on `wip/CM2-SPT-EVENT`; `main` must be cf7f9e3 or later. Expected conflicts are docs only:
    - `docs/BACKLOG_INDEX.md`, `docs/CLAUDE_BACKLOG.md`: the planner commit on this branch holds `main` cf7f9e3's text plus rows 29 and 55, entries 38c and 38d and the revert notes. If `git log cf7f9e3..origin/main -- <file>` is empty, take ours. Otherwise take theirs and re-apply those additions verbatim from the planner commit.
    - `docs/PROGRESS.md`: keep both, newest first.
    - Any conflict in `src/`, `tests/`, `assets/` or `default.project.json`: stop and report.

    Then `lune run tools/check.luau` (1642/1642, unless `main` added tests: then the run's count, all passing) and `art.luau verify` (0 failed). Commit the merge and push.
11. **Studio** (playtester, Rojo on the branch head):
    - Run A: `runPlaytest {mode = "smoke", only = {"53", "51s", "51e", "64"}}`.
    - Run B, in a fresh Play session: `{mode = "smoke", only = {"51s"}}`.

    Both must PASS; read the values below. A FAIL stops the merge: fix or report, never push.
12. **Merge to `main`** (reviewer): `git checkout main && git pull --ff-only`, then `git merge --no-ff wip/CM2-SPT-EVENT -m "merge: V2-SPT, FIRSMALL-B and EVENTROBUX with Robux IDs 0 (CM2-SPT-MERGE)"`. Run `lune run tools/check.luau` again, then push `main`. If `main` moved since step 10 with `src/` or `tests/` changes, repeat steps 10-11 first.
13. **Ticks and records on `main`** (reviewer; commit `docs: CM2-V2-SPT, FIRSMALL-B, EVENTROBUX merged with IDs 0, ticked (CM2-SPT-MERGE)`):
    - `CLAUDE_BACKLOG.md` (backlog entries):
      - Tick 38 CM2-V2-SPT with the note "merged to `main` <SHA> 2026-12-05 with IDs 0; CM2-V2-SPT-ID superseded by CM2-ROBUXID".
      - Tick CM2-FIRSMALL-B: "4 models merged with V2-SPT, step 64 PASS".
      - Tick 38a CM2-EVENTROBUX: "code merged with IDs 0, Studio 51e/51c/51s/52/53 PASS; the event trees still need CM2-EVENTROBUX-m (PC-54) and CM2-ROBUXID; nothing sold until then".
    - `CLAUDE_BACKLOG.md` (Launch order item 3):
      - (2) becomes "DONE 2026-12-05, merged (<SHA>), IDs 0".
      - (3) becomes "code DONE, merged (<SHA>), IDs 0; CM2-EVENTROBUX-m waits on PC-54, the IDs on CM2-ROBUXID".
    - `CLAUDE_BACKLOG.md` (Studio-Test ausstehend):
      - Drop the EVENTROBUX entry.
      - Drop the FIRSMALL-B/V2-SPT/EVENTROBUX clauses from "RC10 merge chain wip branches".
    - `BACKLOG_INDEX.md`:
      - Remove rows 5, 6 and 7 and renumber.
      - Adjust the row numbers in the cut lines and the Recurring line.
      - Update the `Updated:` line.
    - `PROGRESS.md`:
      - SHAs and the check count.
      - The 79e2c75 run, including the intermittent 51s and its cause.
      - Runs A and B with their return strings.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `ShopConfig_Test` | carries the created IDs … | special trees 0, the 22 others as listed |
| `ShopConfig_Test` | marks only products with a working effect as ready | 1-12, VipGuest, PremiumDecor ready; special trees not |
| `ShopView_Test` | tabs / soon items / sections | no SpecialTrees tab; Soon 6, first `TreeFrostcrown` |
| `OfferRotation_Test` | candidates skip zero IDs … | no special tree offered |
Count unchanged: 1642/1642 at the branch head before step 10.

## Playtest (Studio, via playtester)
1. Run A, step 53: return `22 live (Buy/Owned), 6 ComingSoon, …`; no purchase prompt.
2. Run A, step 51s: return ends `on visit v of w`, with w = R's tree count (record w; the failing setup had 7) and v ≤ w. Sale price 1740 (or R's set Medium price).
3. Run A: 51e and 64 PASS with their usual return strings (51e: "… ComingSoon, unlocked once (+199, typical 2090), pack +3 x5 once, kept after rejoin").
4. Run B, step 51s: PASS (second independent run). Record v and w.
5. Smoke 13/13 in both runs.

## Acceptance
- `lune run tools/check.luau`: `CHECK PASS`, tests 1642/1642 on the branch (step 9). After the main merge, all passing.
- `git grep -n "3740076988\|3740077120" -- src tests` returns nothing on `main`. The IDs appear only in `docs/` (backlog CM2-ROBUXID, RELEASE_CHECKLIST, PROGRESS history).
- On `main` no product with ID 0 is `ready`, and step 53 reports 22/6.
- Runs A and B PASS, including 51s twice.
- V2-SPT, FIRSMALL-B and EVENTROBUX are ticked with the notes in step 13. EVENTROBUX-m stays open (`pc`, PC-54), and CM2-ROBUXID stays `owner`.

## Out of scope
- Entering any ID (CM2-ROBUXID, after the owner's direct OK).
- The event tree models (CM2-EVENTROBUX-m, PC-54).
- Customer balance for specials: R4 stays.
- Save tolerance for unknown ids: CM2-SAVETOLERANT, filed by this planner.
