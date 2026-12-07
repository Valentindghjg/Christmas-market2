# CM2-HOTFIX4 — Staff gone after leaving and re-entering a save

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
After leaving a save and re-entering it (switch away and back, in-session rejoin, a new server session), every hired employee stands on the lot again, with the same count and roles, and stays there.

## Source of truth
Owner live report 2026-12-07 (verbatim): "die mitarbeiter despawnen immer wenn man aus dem save geht und dann wieder rein geht". Feature freeze (bug fix only). No schema bump before Thu 2026-12-10 09:00: this plan adds no saved field.

## Implementer tier
Tier: L. Reason: a live bug whose cause was not proven in Studio, touching the save activation path and the staff lifecycle.

## Cause (code evidence, main 12688f7e)
**Save data is not lost.** `state.staff` is written only by the hire (`EmployeeService.lua:51`), rebirth (`CompanyRebirth.lua:104`), the test hook (`CompanyStaff.lua:457`) and migrations. The leave path (`SaveSlotPicker.lua:653-680` → `_unloadShared` → deactivation handler `main.server.lua:1693-1702` → `staff:clearPlot` → `StaffNpcService._remove`, `StaffNpcService.lua:817-835`) changes only runtime fields (`noteStaff` is runtime-only, `CompanyStaff.lua:133-152`). The Employees tab still lists the hires. No recovery path is needed.

**Runtime: two faults together.**
1. **Spawn race on activation.** The session is live as soon as `loadCompany` sets `_sessions[companyId]` (`CompanyStateService.lua:235`). `_play` then yields in `_touch` (`SaveSlotPicker.lua:595` → `_updateProfile`, a DataStore UpdateAsync, `:359`; plus `_ensureInviteCode` `:388`) **before** `_activated` (`:597`) runs `syncPlotWorld` (`main.server.lua:1625-1637`, `:1657`). The staff tick (every 0.25 s, `main.server.lua:1402-1405`) sees a live company with a plot (`plotOf` = `plots:getPlot`, `:175-182`) and spawns the staff (`StaffNpcService.lua:937-951`) on a plot that still shows `clearPlotVisuals` (`:1639-1651`: HQ 1 at the default spot, lot expansion 0, no break area). Then `syncPlotWorld` rebuilds the HQ around them (`WorldService.lua:938-956`; solids non-colliding only 0.5 s, `HqClearance.RESTORE_SECONDS`, players only are moved out, `:887-933`), rebuilds the lot pad, fences and map reserve (`:959-987`) and the break area. Unanchored walking staff end inside new solids or off the ground and are flung or fall out of the world.
2. **Lost avatars are never replaced.** A record is removed only when its session, plot or hire changes (`StaffNpcService.lua:918-936`). A destroyed, dead or fallen avatar leaves its record behind; `position()` returns nil (`StaffNpcWorld.lua:153-169`), every world call is a silent no-op, and step 3 never respawns the role because `self._records[id] ~= nil` (`StaffNpcService.lua:944`). The staff stay invisible for the whole session.

Studio has not reproduced it yet: Playtest P0 records the actual mechanism before the fix.

## Skill checks
- collaboration-mode: autonomous; done = Studio-verified; never claim a Studio result that was not run.
- npc-ai: one owner record per avatar; removal releases a claimed job (`_remove` already does); respawn rate-limited by `Staff.RespawnSeconds`.
- npc-ai: a respawned avatar keeps `SetNetworkOwner(nil)` (unchanged `spawnAvatar`).
- performance: the alive check is O(records) per tick, no new instances or connections; streaming is client-side (streamed-out ≠ lost), so the check runs on the server only.
- server-data: no schema change, no new saved field, `state.staff`/`staffEnergy` untouched by the fix.
- luau-patterns: nothing in `tick` may yield; world calls stay behind `_call` (pcall).
- luau-types: `--!strict` in the new module, typed signatures as below.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/server/Services/StaffPlotGate.lua` | New | Which company's plot shows its current session's save |
| `src/server/main.server.lua` | Change | Gate the staff `plotOf`; mark in `syncPlotWorld`; clear in `clearPlotVisuals` |
| `src/server/Services/StaffNpcService.lua` | Change | Remove and respawn a record whose avatar is lost; `lost` in `snapshot()` |
| `src/server/Services/StaffNpcWorld.lua` | Change | `alive(staffId)` |
| `src/shared/GameConfig.lua` | Change | Two `GameConfig.Staff` keys |
| `tests/studio/Cases/StaffPlotGate_Test.lua` | New | Gate unit tests |
| `tests/studio/Cases/StaffNpcService_Test.lua` | Change | Self-heal, gate contract, re-entry tests |
| `tests/studio/Playtest/Steps/StaffReenter.lua` | New | Runner step 115 |
| `tests/studio/Playtest/RunPlaytest.lua` | Change | Install `"StaffReenter", -- CM2-HOTFIX4 (step 115)` after `"BoostHud"` |

## Data and config
- `GameConfig.Staff.LostDropStuds = 25` (PROVISIONAL): an avatar root more than 25 studs below the plot centre is lost.
- `GameConfig.Staff.LostRadiusStuds = 150` (PROVISIONAL): an avatar root more than 150 studs (horizontal) from the plot centre is lost. The deepest lot is 54 + 6 x 8 = 102 studs deep, 80 wide; parking and pickups are well inside 150.
- Place both after `RespawnSeconds = 5,` with the comment `-- CM2-HOTFIX4: a lost avatar is replaced`.
- Save schema: unchanged (33). No migration.

## Steps
1. **`StaffPlotGate.lua`** (`--!strict`, ModuleScript in Services, no requires):
   - `StaffPlotGate.new()` → `{ _synced = {} :: { [string]: { plotId: string, token: number } } }`.
   - `StaffPlotGate:mark(companyId: string, plotId: string, token: number?)`: `token == nil` removes the company's entry, else stores `{plotId, token}` (overwrites).
   - `StaffPlotGate:clearPlot(plotId: string)`: removes every entry whose `plotId` matches.
   - `StaffPlotGate:plotFor(companyId: string, plotId: string?, token: number?): string?`: returns `plotId` only when `plotId ~= nil`, `token ~= nil` and the entry matches both; else nil.
   - Header comment: "CM2-HOTFIX4: staff appear only on a plot that already shows the current session of their save (syncPlotWorld ran for this session token)."
2. **`main.server.lua`**:
   - Require `StaffPlotGate` next to `StaffNpcService` (line 52 area); `local staffGate = StaffPlotGate.new()` directly before `local staff = StaffNpcService.new(`.
   - Staff `plotOf` becomes `return staffGate:plotFor(companyId, plots:getPlot(companyId), companies:sessionToken(companyId))`. The customer NPC `plotOf` stays unchanged.
   - Last line of `syncPlotWorld`: `staffGate:mark(companyId, plotId, companies:sessionToken(companyId)) -- CM2-HOTFIX4`.
   - First line of `clearPlotVisuals`: `staffGate:clearPlot(plotId) -- CM2-HOTFIX4`.
   - Nothing else changes (the attach path with `state == nil` keeps the host's entry: same session token).
3. **`StaffNpcWorld:alive(staffId: string): boolean`** (after `position`): false when `self._avatars[staffId]` is nil or not `:IsDescendantOf(workspace)`, when the Humanoid is missing or `Health <= 0`, when `HumanoidRootPart` is missing or not in workspace, or when the plot centre (`centerPoint(self._plots[staffId])`) exists and the root is below `center.Y - LostDropStuds` or farther than `LostRadiusStuds` horizontally (world XZ distance to the centre). Without a plot centre: true (unknown counts as alive). Comment: `-- CM2-HOTFIX4: false when the avatar is gone, dead or out of the lot; the director replaces it.`
4. **`StaffNpcService`**:
   - `new`: `self._lostCount = 0`.
   - New `function StaffNpcService:_avatarLost(record): boolean`: false for `record.loadTest`; false unless `type(self._worldAdapter) == "table" and type(self._worldAdapter.alive) == "function"` (test fakes without `alive` never lose an avatar and never warn); else `self:_call("alive", record.id) == false` (a pcall error → nil → not lost).
   - `tick` step 2, the keep branch: first `if self:_avatarLost(record) then` → `self:_remove(record)`; `self._retryAt[record.id] = now + Config.RespawnSeconds`; `self._lostCount += 1`; when `self._lostCount <= 5` warn `[ChristmasMarket2] StaffAvatarLost <record.id> on <record.plotId>`; `else` the existing `_followArea` / level / netter / electric lines. Step 3 respawns the role once the retry time passes (existing `_spawn` retry check).
   - `snapshot()` returns `lost = self._lostCount` as well.
5. **Runner step 115** (`Steps/StaffReenter.lua`, header comment in the style of `Steps/BoostHud.lua`; `addStep("115", "STAFF_REENTER", { "02a", "03" }, fn)`). Constants: `ROLES = { "Cashier", "LotWorker", "LotWorker2" }`, `SAVE_STAFF = "Playtest Staff"`. Helper `staffOk(saveId)` returns (ok, detail): for every role `findStaff(R.plotId, role)` exists, its Humanoid `Health > 0`, its `HumanoidRootPart` is ≤ 25 studs below and ≤ 150 studs (XZ) from the plot `PrimaryPart`; `staffSnapshot().staff` has exactly 3 entries with `companyId == "save:" .. saveId`, roles = `ROLES`; the plot's `Staff` folder holds exactly 3 `Staff_*` models. On failure `detail` lists per role: record state or "no record", model "missing"/"dead"/"Y=<n> d=<n>".
   - (a) `setStaff {userId = R.userId, employeeId = role, count = 1}` and `setStaffEnergy {userId = R.userId, employeeId = role, energy = 100}` per role; `poll(staffOk(ctx.saveA), 20)`; remember `lost0 = staffSnapshot().lost or 0`.
   - (b) Rejoin: `rejoin(R.userId)`; `R.plotId = realPlayer():GetAttribute("PlotId")`; poll staffOk 20 s; `snap(R.userId).staff[role] == 1` for each role; `task.wait(8)`; staffOk again (no poll).
   - (c) Switch: `deleteLeftover(SAVE_STAFF)`; create it (`saveActOk("Save.Create", {name = SAVE_STAFF})`); `playSave(it)`; within 3 s no `Staff_*` on `R.plotId` and no snapshot entry for its company; `playSave(ctx.saveA)`; poll staffOk 20 s; `task.wait(8)`; staffOk again; staff counts 1 each.
   - (d) Cleanup (also on failure, `pcall` per call like other steps): `Save.Delete` of SAVE_STAFF with `confirmName = SAVE_STAFF`; `setStaff` 0 for the three roles of R; within 3 s no `Staff_*` on `R.plotId`.
   - Result: `string.format("rejoin ok, switch ok, 3 staff back, lost +%d", lost - lost0)`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| StaffPlotGate_Test | closed until marked | `plotFor` nil before `mark` |
| StaffPlotGate_Test | open for the marked session only | marked → plot; other token, other plot, nil plot or nil token → nil |
| StaffPlotGate_Test | clearPlot closes that plot only | entry on Plot_01 gone, Plot_02 kept |
| StaffPlotGate_Test | mark with nil token removes | `plotFor` nil afterwards |
| StaffNpcService_Test | a lost avatar is replaced | fake `alive` false once for the Cashier: next tick `despawn` logged, record gone, `snapshot().lost == 1`; no `spawnAvatar` for it before 5 s; after 5 s one new `spawnAvatar`, record back, `lost` stays 1 |
| StaffNpcService_Test | a world without alive never loses an avatar | existing fake, 40 ticks: no `despawn`, `lost == 0` |
| StaffNpcService_Test | load staff are never checked | `spawnLoad` with `alive` false: load record stays |
| StaffNpcService_Test | no staff while plotOf is closed | company live and hired, `h.plots[A] = nil` for 8 ticks: no `spawnAvatar`; set the plot: spawn on the next tick |
| StaffNpcService_Test | re-entry respawns every hire | hire Cashier + LotWorker, tick; `unloadCompany(A)`, tick (records gone); `loadCompany(A, 42)`, tick: both records back with the new token, `state.staff` Cashier/LotWorker still 1 |

Fake world `alive`: `function world:alive(staffId) return self.lost[staffId] ~= true end` with `world.lost = {}`, only in the new tests' harness (the shared `fakeWorld` gets an optional `withAlive` flag; default off so existing tests are unchanged).

## Playtest (Studio, via playtester)
Runs now (live hotfix, save activation path). Place 92354134900807, `ServerStorage.StudioTestHook`.
- **P0 (before the fix, cause evidence):** at the first commit that adds only step 115 and its install line (no `src/` change), run `runPlaytest {mode="smoke", only={"115"}}`. Expected FAIL; record the failure detail (record without model, dead, fallen or flung) in PROGRESS. A PASS means Studio did not reproduce: record that; the fix still ships.
- **P1:** at the final commit, `runPlaytest {mode="smoke", only={"115"}}` → PASS (rejoin and switch, 3 staff back each time, still alive after 8 s). Report `lost +N`; N > 0 is a finding (the gate alone did not suffice), not a failure.
- **P2 (new server session = rejoin):** hire Cashier and LotWorker on R via `setStaff` (hook), wait 20 s, stop Play (BindToClose saves), start Play, start the same save: within 20 s `Staff_Cashier` and `Staff_LotWorker` stand on R's plot, `staffSnapshot` has 2 records for R, `snapshot(R).staff` 1/1. Then `setStaff` 0 for both.
- **P3:** `runPlaytest {mode="smoke"}` → 13/13 PASS (step 19 flush and rejoin included). Console: no `StaffWorldFailed`; `StaffAvatarLost` lines only as reported in P1.

## Acceptance
- Checks: `lune run tools/check.luau` green (stylua, selene, headless = previous count + 9, rojo build).
- After leave + re-enter, switch away and back, and a new server session, every hired role stands on the lot (same count and roles) and is still there 8 s later.
- `state.staff` and `staffEnergy` unchanged by the fix; schema stays 33; no new saved field.
- A lost avatar (destroyed, dead, below or far off the lot) is replaced within `RespawnSeconds` + one tick, its claimed order released.

## Out of scope
- Customer NPCs and cars in the same activation window (not reported; the customer `plotOf` stays as is).
- Moving `_touch` after `_activated` or other save-flow reordering (save-path risk during the freeze).
- Staff look, energy balance, the Lot Manager computer path.
