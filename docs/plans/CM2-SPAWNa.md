# CM2-SPAWNa — Join from the air, server: lot hold, save start, character

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.
Split of CM2-SPAWN (tier L budget): **a** = server join state machine + headless tests (this plan), **b** = client lot picker and save panel, flag flip, cleanup (`docs/plans/CM2-SPAWNb.md`). a is additive: with `GameConfig.Start.AirJoin = false` the KID1 join stays as it is; b sets it to `true`.

## Goal
The server can hold a lot for a browsing player, start a save on that lot (creating one Solo save for a first-time player, once), keep characters off the ground until Start under `AirJoin`, and spawn them at the lot entrance.

## Source of truth
PRODUCT_SPEC "Join flow" (1)-(5); DECISION_LOG 2026-11-30 "join flow: lot first, then save"; backlog CM2-SPAWN Accept (a)-(e); amends `docs/plans/CM2-KID1.md` (its `startChoice`/auto-claim are removed in b).

## Implementer tier
Tier: L. Reason: plot claim concurrency (hold vs. claim), save auto-create idempotency, new remote actions with validation and rate limits, join path around the session lock.

## Skill checks
- data/server-data: the auto-create stays the existing `_ensureStartSave` transform ("no saves" re-checked inside; at most one save across rejoin and two servers); a failed profile read never writes.
- security: every new payload field validated in `Protocol.validateSaveRequest` (only listed keys; `plotId` must be in `GameConfig.PersonalPlotIds`; `saveId` optional but `isSaveId` when present); the client never names a plot it does not hold; holds are per user, never transferable.
- networking: actions on the existing `SaveAction` remote with `{ok, errorCode, revision, data}`; `RemoteFunction` calls stay short (no yields in Hold, Release, Lots).
- rate limits: per action in `GameConfig.Saves.RateLimits` (values below); `RateLimited` before any store call.
- concurrency: Luau runs one handler at a time between yields; hold, claim and release never yield, so two players racing for a plot get one winner. Start is serialized by the existing `_busy` flag; a second Start after success returns the same result (idempotent).

## Files
| File | New/Change |
|---|---|
| `src/server/Services/PlotService.lua` | Change: holds, clock |
| `src/server/Services/SaveSlotJoin.lua` | New merged part of SaveSlotService |
| `src/server/Services/SaveSlotService.lua` | Change: merge list, `_handle` dispatch |
| `src/server/Services/SaveSlotPicker.lua` | Change: `_plotFreeFor`, `_play` hold claim |
| `src/shared/Protocol.lua`, `src/shared/GameConfig.lua`, `src/shared/LotChoice.lua` | Change |
| `src/server/Services/WorldService.lua` | Change: `EntranceSpawn` part |
| `src/server/main.server.lua` | Change: AirJoin branches, hold release, funnel |
| `src/server/Services/StudioTestService.lua` | Change: hook `leaveSave` |
| `tests/studio/Cases/JoinFlow_Test.lua` | New |
| `tests/studio/Cases/PlotService_Test.lua`, `LotChoice_Test.lua`, `Protocol_Test.lua` | Change: new tests |
| `tests/headless/run.luau` | Change: module path `SaveSlotJoin` |

## Data and config
- No save schema or profile version change.
- `GameConfig.Start` (keep existing keys; b removes two): `AirJoin = false` (b: true), `HoldSeconds = 60` (PROVISIONAL, ticket), `EntranceOutside = 4` (PROVISIONAL; studs outside the gate pivot along the lot depth), `LotRefreshSeconds = 3` (PROVISIONAL; used by b). Comment: "CM2-SPAWN: join from the air".
- `GameConfig.Saves.RateLimits`: `["Save.Lots"] = { limit = 20, window = 10 }`, `["Save.Hold"] = { limit = 10, window = 10 }`, `["Save.Release"] = { limit = 10, window = 10 }`, `["Save.Start"] = { limit = 10, window = 60 }` (PROVISIONAL; Lots as Save.Plots, Start as Save.Play).
- Player attribute `JoinSaveId` (string?): set at join under AirJoin when one of the player's saves is live on this server; cleared on activation next to `PlotPickSaveId`.

## Steps
1. **PlotService** (`PlotService.new(plotIds, clock: (() -> number)?)`, default `os.clock`). Hold record `self._holds[plotId] = { userId: number, expiresAt: number }`, `self._holdOf[userId] = plotId`. A hold is *live* while `clock() < expiresAt`.
   - `hold(userId: number, plotId: string, seconds: number): (string?, string?)` — not `has` → `nil, "UnknownPlot"`; claimed → `"PlotTaken"`; live hold of another user → `"PlotTaken"`; else release the user's hold on any other plot, write the record (same plot again renews), return `plotId`.
   - `releaseHold(userId): boolean` — clears `_holdOf[userId]` and the plot record if it is the user's; false without one.
   - `heldPlot(userId): string?` — the user's plot while the hold is live.
   - `hasHold(userId): boolean` — a record exists (live or expired).
   - `holdUserOf(plotId): number?` — the live holder.
   - `claimHeld(holderId: string, userId: number): (string?, string?)` — invalid holder → `"InvalidHolder"`; existing claim of holderId → it (and `releaseHold(userId)`); no record → `"NoHold"`; plot claimed → `"PlotTaken"`; live hold of another user → `"PlotTaken"`; else claim it (also after the user's own hold expired, when nobody else took it), drop the hold, return plotId.
   - `claim`: a plot with a live hold is not free (also as preferred). `claimExact`: live hold → `"PlotTaken"`. `freeCount`: excludes plots with a live hold.
2. **LotChoice** (pure): `LotChoice.step(index: number, delta: number, count: number): number` = `((index - 1 + delta) % count) + 1` (count < 1 → 1). `LotChoice.nearestToCentre(plots: { Plot }): string?` = `nearest(plots, d)` with `d(plotId)` = `math.sqrt(x^2 + z^2)` of `MapLayout.PLOTS[number]` of that row (nil when missing).
3. **Protocol**: `SaveActions.Lots = "Save.Lots"`, `Hold = "Save.Hold"`, `Release = "Save.Release"`, `Start = "Save.Start"` (comment "Join from the air (CM2-SPAWN)"). Payload keys: Lots `{}`, Hold `{ plotId = true }`, Release `{}`, Start `{ saveId = true }`. The generic `saveId` check skips Start (like Teleport); Start: `saveId ~= nil and not isSaveId` → `"InvalidSaveId"`. Hold: `plotId` not in `PersonalPlotIds` (incl. nil) → `"InvalidPlotId"`.
4. **SaveSlotJoin.lua** (`--!strict`, header like SaveSlotStart: "join from the air (CM2-SPAWN): lot list, lot hold, save start"). Requires SaveSlotShared, SaveProfile, LotChoice, MapLayout, GameConfig. Responses use `failure(code)` as in SaveSlotPicker.
   - `_firstVisit(profile): boolean` = `#saves == 0` or (`#saves == 1` and `saves[1].role == "Owner"` and `saves[1].lastPlayedAt == 0`).
   - `_lots(userId)` → `ok`, `data = { total, plots, heldPlotId, startIndex }`; rows `{ plotId, number, side, free, mine }` in `plotIds()` order (`side` as `_plotChoices`); `free` = no claim and (no live hold or held by the caller); `mine` = live hold by the caller. `startIndex`: index of `heldPlotId`, else of `LotChoice.nearestToCentre(rows)`, else 1.
   - `_hold(userId, profile, payload)` — active save → `"AlreadyPlaying"`; `self._plots:hold(userId, payload.plotId, START.HoldSeconds)` error → that code; ok → `data = { plotId, seconds = START.HoldSeconds, firstVisit = _firstVisit(profile), saves = self:_listView(profile, nil, true), maxSaves = SAVES.MaxSavesPerPlayer }`.
   - `_release(userId)` → `ok`, `data = { released = self._plots:releaseHold(userId) }`.
   - `_start(userId, profile, payload)`:
     1. Active save A: `payload.saveId == nil` or its company is A → `ok`, `data = { saveId = saveIdOf(A), plotId = getPlot(A), created = false }`; else `"AlreadyPlaying"`.
     2. `saveId == nil`: entry = `_startEntry(profile)`; nil → `_ensureStartSave(userId)` (error → failure; `created` from it), entry = `_startEntry(ensured)` (nil → `"ProfileCorrupt"`). Given saveId not in profile → `"SaveNotFound"`.
     3. `companyId`; `useHold = self._plots:hasHold(userId) and self:_needsPick(companyId)`; no hold and `_needsPick` and `self._plots:freeCount() > 0` → `"NoHold"`.
     4. `self:_play(userId, saveId, { holdUserId = if useHold then userId else nil, attempt = <arrival attempt as in the Save.Play branch> })`. Success: clear `_arrivals[userId]`, `releaseHold(userId)`, `ok`, `data = { saveId, plotId, created }`. Failure: `{ ok = false, errorCode = err or "InternalError", data = data }`; the hold stays.
   - `liveSaveFor(userId): string?` — first row of `_listView(profile)` whose company has `_members` or a plot here (`not _needsPick`); nil without a cached profile.
5. **SaveSlotService**: add `require(SaveSlotJoin)` to the merge list after SaveSlotStart; `_handle` branches for the four actions (Lots, Hold, Release, Start). Header comment lists SaveSlotJoin.
6. **SaveSlotPicker**: `_plotFreeFor` returns false when `holdUserOf(plotId)` is another user. `_play` load loop: before the `settings.plotId` branch, `if settings.holdUserId ~= nil then plotId, heldError = self._plots:claimHeld(companyId, settings.holdUserId)`; failure → `_endLoad`, release the location when idle (as the `PlotTaken` path), return `false, heldError`.
7. **WorldService** plot build, after `Spawn`: part `EntranceSpawn` (4 × 0.2 × 4, `Transparency = 1`, `CanCollide/CanQuery/CanTouch = false`, anchored), position `lotPosition(plot, gx, gz + Start.EntranceOutside, lotTop(plot) + 0.1)` with `gx, gz = LotArt.gatePose()`, oriented `CFrame.lookAt(pos, Vector3.new(pos.X, pos.Y, center.Z))` (faces the lot).
8. **main.server.lua**:
   - Top: `Players.CharacterAutoLoads = not config.Start.AirJoin`.
   - `spawnAtClaimedPlot`: part name `if config.Start.AirJoin then "EntranceSpawn" else "Spawn"`; EntranceSpawn → `PivotTo(spawn.CFrame + Vector3.new(0, 3, 0))`.
   - Under AirJoin: activation handler: `JoinSaveId = nil`; no `player.Character` → `task.spawn(player.LoadCharacter, player)`. `CharacterAdded`: connect the humanoid's `Died` → `task.delay(Players.RespawnTime, …)` `LoadCharacter` while `isInGame(player)`, the character is still `player.Character` and `PlotId` is set.
   - `onPlayerAdded`, after the `noFreePlotJoin` block: AirJoin → `player:SetAttribute("JoinSaveId", saveSlots:liveSaveFor(player.UserId))` and `return`; else `startPlayer(player)` as today.
   - `PlayerRemoving`: `plots:releaseHold(player.UserId)` first.
   - `handleSaveAction`: Start ok → `funnel:mark(player, "SaveChosen")`; Start failures never set `CompanyError`.

9. **StudioTestService** `commands.leaveSave({userId})`: real player (`NoPlayer`), `saveSlots:leave(userId)` → `success(true)` or `failure(tostring(code))`. No start runs afterwards.

## Tests (headless)
`JoinFlow_Test` copies the fake-store `setup` of `StartFlow_Test` (with a fake clock passed to `PlotService.new`); requests through `service:handle` with full envelopes.
| File | Test name | Asserts |
|---|---|---|
| JoinFlow_Test | browse, hold, start on the held plot | Lots `startIndex` 2 (Plot_02), Hold ok, `firstVisit` true, Start `{}` → starter save on Plot_02 |
| JoinFlow_Test | first visit without saves creates one Solo save, once | Start twice + rejoin: `created` once, 1 save stored |
| JoinFlow_Test | two servers create only one start save | as StartFlow test 3 via Start |
| JoinFlow_Test | back frees the hold | Release → other user holds the plot |
| JoinFlow_Test | an expired hold frees the plot | clock +61: other user holds it; first user's Start → `PlotTaken` |
| JoinFlow_Test | an expired hold nobody took still starts | clock +61, Start → ok on that plot |
| JoinFlow_Test | two players race for one plot | A holds, B Hold → `PlotTaken`; B's Lots shows it not free |
| JoinFlow_Test | start without a hold is refused | `NoHold`, no load |
| JoinFlow_Test | returning player: saves last-played first | Hold `saves[1]` = last played, `firstVisit` false |
| JoinFlow_Test | double start loads once | second Start: same saveId and plotId, 1 activation |
| JoinFlow_Test | hold and start refused while playing | `AlreadyPlaying`; Start of the active save → ok |
| JoinFlow_Test | a teammate's live save starts without a hold | save loaded by owner here → member Start ok on that plot, `liveSaveFor` = it |
| JoinFlow_Test | an unreadable profile fails closed | `ProfileUnavailable`, 0 writes |
| PlotService_Test | holds block claims and expire | `claim`, `claimExact`, `freeCount` skip a live hold; free after expiry |
| PlotService_Test | claimHeld converts the own hold | plot claimed, hold gone, `heldPlot` nil |
| LotChoice_Test | step wraps both ways | `step(6,1,6)=1`, `step(1,-1,6)=6`, `step(3,1,6)=4` |
| LotChoice_Test | nearest to centre with tie by number | all free → Plot_02; 2 taken → Plot_05 |
| Protocol_Test | join actions validate their payloads | Hold bad/nil plotId → `InvalidPlotId`; Start bad saveId → `InvalidSaveId`, nil ok; extra key → `UnexpectedField` |

## Playtest (Studio, via playtester)
Studio now (saves, world wiring); `AirJoin` stays false here (b checks the air join). Smoke run, then by hooks (`T:Invoke("saveAction", {userId, action, payload})`, R = real player, S = shadow):
1. `T:Invoke("leaveSave", {userId = R})` → ok, `ActiveSaveId == nil`; R `Save.Lots` → ok, `total == 6`, every row has `free`.
2. S `Save.Hold {plotId = P}` (P = a free plot) → ok; R `Save.Hold {plotId = P}` → `PlotTaken`; S `Save.Release` → ok; R `Save.Hold P` → ok.
3. R `Save.Start {saveId = <"Playtest A">}` → ok, attributes `ActiveSaveId`, `PlotId == P`, `CompanyReady`; second Start → same data.
4. Read `workspace.ChristmasMarketWorld.Plots[P].EntranceSpawn` exists, outside the gate, `LookVector` toward the lot centre.
5. Cleanup: R `Save.Play {saveId = <"Playtest A">}` if not active.

## Acceptance
- `lune run tools/check.luau` PASS; tests `<last PROGRESS count> + 18`.
- With `AirJoin = false` the KID1 join, step 81 and all existing steps PASS unchanged.
- Hold, Release, Lots, Start validated, rate-limited, idempotent; racing players get one winner; first visit creates at most one save.

## Out of scope
Client UI, the flag flip, removal of KID1 auto-start/`AutoClaimSeconds`/`FallbackPickerSeconds`, StartFlow cleanup and the runner change (all CM2-SPAWNb).
