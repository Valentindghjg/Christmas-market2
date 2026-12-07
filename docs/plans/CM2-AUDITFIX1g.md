# CM2-AUDITFIX1g — Studio walkthrough fixes: placement start spot, quest buttons, auto-open, checks

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The first tree ghost starts on a spot where it can be placed; unfinished quests do not look claimable; the Quests window opens by itself only when there is something to claim, once per session; upgrade rows never read "6 of 5"; and two Studio checks prove that a save that is not loaded does not earn money and find what eats real clicks.

## Source of truth
`docs/audit/CM2-AUDIT1.md` section B: AU-52 (B-07), AU-55 (B-10), AU-56 (B-17), AU-57 (B-18 "6 of 5"), AU-64 (B-12), AU-53 (B-22 check), AU-54 (B-03 check). PRODUCT_SPEC "Day/night" (no offline progress). Runs after CM2-AUDITFIX1f on `wip/CM2-AUDITFIX1`.

## Implementer tier
Tier: M. Reason: a placement search over the server's validity rule plus two Studio check steps; no schema, money or remote change.

## Skill checks
- gui: the search never moves a ghost the player has already aimed; only the start spot changes.
- luau: `Stocking.nearestValid` pure, deterministic order, bounded (at most 400 checks).
- gui: a disabled button looks disabled (`UiKit.setEnabled`), not only `Active = false`.
- localization: one new key, en and de within the label class.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/Stocking.lua` | Change | `nearestValid` |
| `src/client/StockingMode.client.lua` | Change | Start pointer on a valid spot |
| `src/client/QuestPanel.lua` | Change | Disabled look, "Not yet", auto-open rule |
| `src/shared/LandView.lua` | Change | Clamp met count rows |
| `src/shared/Localization.lua` | Change | `questNotYet`, `teamNoCode` |
| `src/client/WorldLabels.client.lua` | Change | Hook `clickblockers` |
| `src/server/Services/StudioTestService.lua` | Change | Hooks `companyLoaded`, `peekSummary` (test only, inert live) |
| `tests/studio/Cases/Stocking_Test.lua`, `LandView_Test.lua`, `Localization_Test.lua` | Change | New cases; `questNotYet` in LABEL_KEYS |
| `tests/studio/Playtest/Steps/AuditFix.lua` | Change | Steps 127, 128 |

## Data and config
- `GameConfig.Placement.StartSearch = { step = 2, maxRadius = 24 }` (PROVISIONAL; studs, lot frame).
- `questNotYet`: en "Not yet", de "Noch nicht" (label).
- `teamNoCode` (B-12, the line above "Invite friends"): en "Solo save: friends can visit, not join.", de "Solo: Freunde können besuchen, nicht mitspielen." (`saveErrorSoloNoCode` stays).

## Steps
1. `Stocking.nearestValid(input: LayoutInput, x: number, z: number, sizeId: string, step: number, maxRadius: number): Position?`: if `Stocking.check(input, x, z, sizeId)` passes return `{ x, z }`; else for ring `r = step, 2*step, …, maxRadius` test the points `(x + dx, z + dz)` with `dx, dz` in multiples of `step`, `max(|dx|, |dz|) == r`, ordered by distance then by `dx`, then `dz`; return the first that passes (positions rounded with `Stocking.round`); nil if none.
2. `StockingMode.start`: after the start `pointer` is computed (player look point), build the same `LayoutInput` `render` uses and set `pointer = Stocking.nearestValid(input, pointer.x, pointer.z, sizeId, step, maxRadius) or pointer`. Later pointer moves (mouse, touch, gamepad) are unchanged.
3. `QuestPanel.setButton(button, text, active)`: `button.Text = text`, `UiKit.setEnabled(button, active, if active then PRIMARY else SAND)` (replaces `setFill` + `Active`). A row that is not claimed, not locked and not `complete` shows `questNotYet` (claimable rows keep `questClaim`).
4. `QuestPanel.checkAutoOpen`: new state `"NothingToClaim"` when `dailyClaimable()` is false (checked after `"Tutorial"` and the CM2-AUDITFIX1a `"AfterTutorial"` state); the auto-open happens at most once per session: the reset of `autoOpened` on a save switch (today line ~618) is removed.
5. `LandView.rowLine`: for rows other than `Cash` and `LotManager`, when `met` is true and both are numbers, `args = { math.min(row.have, row.need), row.need }`.
6. Hook `clickblockers(x, y)` (WorldLabels): `PlayerGui:GetGuiObjectsAtPosition(x, y)` → list of `{ path = GetFullName(), active = Active, zIndex, displayOrder = ScreenGui DisplayOrder, modal = (GuiButton and Modal) }`, top first, at most 15.
7. `StudioTestService` (`StudioTestHook` BindableFunction, same dispatch as its existing actions): actions `companyLoaded` `{ companyId }` → boolean (the companies service holds a session) and `peekSummary` `{ companyId }` → `{ cash }` (PersistenceService `peekSummary`).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `Stocking_Test.lua` | nearest valid start | a start inside a KeepClear box returns a spot outside it within 24 studs; a valid start returns itself; a fully blocked input returns nil; same input twice → same result |
| `LandView_Test.lua` | met rows clamp | LotExpansion have 6, need 5, met → args {5, 5}; unmet {3, 5} stays; Cash row unclamped |
| `Localization_Test.lua` | (existing) | `questNotYet` within limits |

## Playtest (Studio, via playtester)
1. **127 SAVE_IDLE_NO_EARN** (needs "02a"; budget 240 s; B-22): R plays save A, stocks and sells until cash rose; switch to save B (`Save.Play`); within 15 s `companyLoaded(A)` is false; record `peekSummary(A).cash` at t0 (after the leave's final write) and at t0 + 180 s while B runs with customers → equal. Then switch back to A: its cash equals the t0 value (no offline income).
2. **128 START_SPOT** (needs "02a"): fresh save T, the playtester calls client hook `stockghost` "open 1", then `stockghost` "state" → the first slot is valid (`placeCount >= 1`) without any "spot" call.
3. Playtester: the Quests window does not open after a save switch; an unfinished quest shows a grey "Not yet".
4. **Owner manual check (B-03):** in visible Studio or live, click the computer tray tiles and the Come-back card buttons with the real mouse late in a session (after a first sale burst and a purchase celebration); if a click does nothing, call hook `clickblockers` at that point and post the list.
5. **Owner look-checks at 666x374 (B-01, B-02):** Quests/Rewards, Advent, Event shop, Radio, Crate, Come-back card and the save picker show no cut words; a cut becomes a `now` amendment, else the portrait layout stays `later` (CM2-PORTRAITUI).

## Acceptance
- Checks green; test count = previous + new cases.
- 127 PASS proves that a save that is not loaded earns nothing; a FAIL is a P1 money bug and stops the batch merge.
- 128 PASS; no unfinished quest shows "Claim".

## Out of scope
Marking keep-clear zones on the ground, the portrait dialog layout, the save picker redesign, the other B rows marked `later`.

## Amendment 1 (planner-high 2026-12-07)
1. `teamNoCode` en = "Solo: friends can visit, not join." (6 words, HINT_KEYS limit); de unchanged.
2. `GameConfig.Placement.StartSearch = { step = 2, maxRadius = 18 }` (19 x 19 = 361 spots, within the 400-check bound). The Stocking_Test case "within 24 studs" becomes "within 18 studs".
3. Files: `src/shared/GameConfig.lua` | Change | `Placement.StartSearch` (add to the table above).

