# CM2-ADVNEW — Advent: doors before a new player's first day are not "Missed"

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A player whose profile starts during the calendar (e.g. an ad player on Dec 6) sees the doors before that day as plain past doors (closed art, number only), not grey "Missed". Display only: the server rules of CM2-ADVRULES stay as they are.

## Source of truth
- DECISION_LOG "2026-12-03 — owner: favorite prompt, invite button, Advent for new players, community boost", item 3.
- Backlog entry CM2-ADVNEW (acceptance a-e); plan CM2-ADVRULES (door states, `DoorMissed`); CM2-ONB6 legacy rule (`WelcomeGift.isEligible`: `legacyState == "Done"` = pre-existing player).

## Implementer tier
Tier: M. Reason: a derived read-only view value across shared maths, a server service, a Studio hook and the client panel; no save write, no schema, no money, `Advent.Open` unchanged.

## Skill checks
- roblox-networking / roblox-security: the "before" state is cosmetic; `Advent.Open` keeps answering `DoorMissed` for every past door; the attribute is server-set, the client never decides rewards.
- roblox-data: no schema change; `createdAt` and `legacyState` are only read (via `SaveSlotService:welcomeGiftOf`, a cached copy); no `UpdateAsync`.
- roblox-luau-core: `firstDayOf` is pure and total (any input → integer 0..24, never errors); dates only through `AdventCalendar.dateOf` (UTC integer maths, no `os.date`).
- roblox-gui: UI shows server state; the "before" door is `Active = false`, not tappable, no pulse.
- roblox-localization: new text only through `Localization` keys (en + de).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/AdventCalendar.lua` | Change | `firstDayOf` |
| `src/server/Services/AdventService.lua` | Change | attribute `AdventFirstDay`, test override |
| `src/server/Services/StudioTestService.lua` | Change | command `adventFirstDay` |
| `src/shared/UiTheme.lua` | Change | `adventDoorState` 4th arg, `AdventDoorArt.before` |
| `src/client/AdventPanel.lua` | Change | `before` state, attribute listener |
| `src/shared/Localization.lua` | Change | `adventDoorBefore` (en + de) |
| `tests/studio/Cases/AdventCalendar_Test.lua` | Change | new test |
| `tests/studio/Cases/AdventService_Test.lua` | Change | new test |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | asserts in the existing advent door test |
| `tests/studio/Playtest/Steps/Advent.lua` | Change | step 71 sub-step (8), cleanup, header |

Do not touch `SaveSlotService.lua`, `SaveProfile.lua`, `WelcomeGift.lua`, `GameConfig.lua`, `main.server.lua`.

## Data and config
No config key, no save field. Player attribute `AdventFirstDay`: integer 0..24, 0 = none (the ADVRULES board).

## Steps
1. `AdventCalendar.firstDayOf(createdAt: unknown, legacyState: unknown, now: number): number`, after `dateOf`:
   - return 0 if `legacyState == "Done"`;
   - return 0 unless `type(createdAt) == "number"`, `createdAt == createdAt`, `createdAt ~= math.huge`, `createdAt >= 0`;
   - `local created, current = dateOf(createdAt), dateOf(now)`; return `created.day` when `created.year == current.year and created.month == Config.Month and created.day <= Config.LastDay`, else 0.
   Header comment: `-- CM2-ADVNEW: the Dec day the profile began (0 = none); display only, Advent.Open is unchanged.`
2. `AdventService`:
   - `new`: `self._firstDayOverride = nil`.
   - `refresh`: after the `AdventOpened` line: `local _, facts = self._saveSlots:welcomeGiftOf(userId)`; `local firstDay = self._firstDayOverride` and when nil: `AdventCalendar.firstDayOf(if facts then facts.createdAt else nil, if facts then facts.legacyState else nil, now)` with `now = self:_now()` (compute once, also used for `view`); `self._setAttribute(userId, "AdventFirstDay", firstDay)`. Update the refresh comment to name `AdventFirstDay`.
   - New `function AdventService:setFirstDayForTest(day: number?)` sets `self._firstDayOverride = day` (comment: Studio test instrument only).
3. `StudioTestService`: after `commands.adventNow`, new `commands.adventFirstDay(arg)`: `arg` table; `arg.clear == true` → nil, else `isWhole(arg.day, 0, 24)` or `failure("BadArgument")`; `context.advent:setFirstDayForTest(day)`; `context.advent:refreshAll(saveSlots:activeUserIds())`; `return success(true)`. Comment: `-- Advent (CM2-ADVNEW): overrides AdventFirstDay ({day 0..24}) or clears it ({clear = true}).`
4. `UiTheme.adventDoorState(door: number, today: number, opened: number, firstDay: number?): string`, order: opened bit → `"opened"`; `door == today` → `"ready"`; `door < today and firstDay ~= nil and door < firstDay` → `"before"`; `door < today` → `"missed"`; else `"closed"`. `UiTheme.AdventDoorArt.before = "art_advent_door_closed" -- CM2-ADVNEW: plain past door, untinted`.
5. `AdventPanel.lua`:
   - `renderDoors`: `local firstDay = numberAttribute("AdventFirstDay")`; pass it as 4th arg.
   - New branch before `"missed"`: `elseif state == "before" then stateKey, color, active = "adventDoorBefore", ROW, false -- CM2-ADVNEW`.
   - Art: `AdventDoorArt.before` resolves to the closed art; the existing code already uses `art_advent_door_missed` and `MISSED_TINT` only for `state == "missed"`, so "before" gets `NO_TINT` and the number plate. No pulse (only `"ready"` pulses). Fallback without art: fill `ROW`, text from `adventDoorBefore`.
   - Add `"AdventFirstDay"` to the attribute list that connects `update` (line ~477).
6. `Localization.lua`: `adventDoorBefore = "%d"` in the en table after `adventDoorMissed`, and `adventDoorBefore = "%d"` in the de table after its `adventDoorMissed`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| AdventCalendar_Test | new "finds a new player's first Advent day" | `now` = `utcTime(2026,12,8,12)`: created `utcTime(2026,12,6,9)` → 6; `utcTime(2026,11,20,12)` → 0; `utcTime(2025,12,6,12)` → 0; Dec 6 2026 with legacy `"Done"` → 0, with `"None"` → 6; `nil`, `"x"`, `0/0`, `math.huge`, `-5` → 0; `utcTime(2026,12,24,23)` → 24; `utcTime(2026,12,25,1)` → 0 |
| AdventService_Test | new "sets AdventFirstDay without changing Advent.Open" | `setup(true)` (profile created Dec 3, legacy `None`); `env.advent:refresh(USER)` → `AdventFirstDay` 3; `env.now = DEC_6_NOON`; refresh → 3; door 1 → `DoorMissed`, cash unchanged; `setFirstDayForTest(6)`, refresh → 6, door 5 → `DoorMissed`; `setFirstDayForTest(nil)`, refresh → 3 |
| UiTheme_Test | existing advent door test, add | `(2,8,0,6)` → `"before"`; `(5,8,0,6)` → `"before"`; `(6,8,0,6)` → `"missed"`; `(7,8,0,6)` → `"missed"`; `(8,8,0,6)` → `"ready"`; `(9,8,0,6)` → `"closed"`; `(2,8,2,6)` → `"opened"`; `(2,8,0,0)` → `"missed"`; `(2,8,0,nil)` → `"missed"`; art loop list gets `"before"` |
Expected count: previous run + 2. Existing Advent tests stay unchanged and green.

## Playtest (Studio, via playtester)
Step 71 `ADVENT_CALENDAR`: new sub-step (8) between (6) and (7); header comment gets "(8) Dec 8 with `adventFirstDay` 6: `AdventFirstDay` 6, door 5 `DoorMissed` with cash unchanged; cleared → `AdventFirstDay` an integer 0..24".
1. (8) `call("adventFirstDay", { day = 6 }) == true`; `adventNow(DEC_6_NOON + 2 * DAY_SECONDS)`; `attribute("AdventFirstDay") == 6`; door 5 → `DoorMissed`, cash unchanged; `call("adventFirstDay", { clear = true }) == true`; `AdventFirstDay` is a whole number 0..24.
2. Cleanup in the `addStep` wrapper: add `pcall(call, "adventFirstDay", { clear = true })` beside the other clears. Return text gains ", new-player doors display only".
3. Manual (desktop, after step 71): `adventSet` clear, `adventNow` Dec 8 12:00 UTC, `adventFirstDay {day = 6}`, open the Advent board: doors 1-5 closed art with plain number plates "1".."5", no "Missed" art or grey tint, not tappable; doors 6 and 7 Missed; door 8 Open and pulsing. Then `adventFirstDay {day = 0}`: doors 1-7 Missed (ADVRULES board). Clear both overrides; `probe ""` 0.

## Acceptance
- `lune run tools/check.luau` PASS (count previous + 2), ui_scan 0.
- (a) `firstDayOf` cases above; (b) `AdventFirstDay` set beside `AdventOpened` on every refresh; (c) `before` state: closed art, `%d` label, no Missed art or tint, not tappable; doors `>= AdventFirstDay` keep the ADVRULES states; (d) `Advent.Open` and `claimable` unchanged, no diff in `AdventCalendar.open`/`view`; (e) step 71 (8) PASS and the manual board reading recorded.
- No save write, no schema change, no diff in `SaveSlotService.lua`.

## Out of scope
- Letting a new player open earlier doors or any compensation reward.
- Profiles older than Dec 1 or legacy players (`Done`): unchanged ADVRULES board.
- The Return panel and HUD badge (they read `AdventClaimable` only).
