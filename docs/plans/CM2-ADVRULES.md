# CM2-ADVRULES — Advent: missed doors lapse, Limited decor on the Advent Sundays

Written by: `planner-high` (Opus 5.5) for tier L. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Only today's Advent door can be opened; a door not opened on its day is lost ("missed"). On each Advent Sunday in the calendar (Dec 6, 13, 20) the door always gives cash, reputation and one Limited decor item; Limited items carry a "Limited" tag in the decor crate.

## Source of truth
- DECISION_LOG "2026-12-03 — owner: Advent reveal, Limited decor on Advent Sundays, missed doors lapse" (supersedes "Missed doors can be opened until Dec 24", PRODUCT_SPEC "Advent calendar").
- PRODUCT_SPEC "Events" (Advent Sundays 2026-11-29, 12-06, 12-13, 12-20; Nov 29 lies before the calendar, so 3 Sunday doors).
- Plans CM2-A1 (calendar, save field `advent`, idempotent bit), CM2-ADVART (door art per state).

## Implementer tier
Tier: L. Reason: changes the server validation of `Advent.Open`, a money and inventory grant (which doors pay, which decor goes into `decorInventory`).

## Skill checks
- roblox-networking: the door number stays attacker-controlled; the rule "door == server today" is enforced in `AdventCalendar.open` inside the profile `UpdateAsync` (server), never in the client.
- roblox-security: rewards come only from `GameConfig.Advent.Doors` on the server; the client's "missed" look is cosmetic, the server answers `DoorMissed`.
- roblox-data: no schema change; the `advent = { year, opened }` mask and `decorInventory` keep their shape (no bump; next free schema stays 29).
- Idempotency unchanged: the profile bit is set before the grant; a refused grant reverts only that bit (CM2-A1).
- roblox-gui / roblox-localization: new text only through `Localization` keys (en + de); kid-simple word limits (label ≤ 3, error ≤ 8).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `Advent`: Doors 13, 16, 20, 21; new `SundayDoors`, `SpecialDoors`; header comment |
| `src/shared/AdventCalendar.lua` | Change | `open` refuses past doors (`DoorMissed`); `view.claimable` 0 or 1; `isLimitedDecor`, `isSpecialDoor` |
| `src/shared/UiTheme.lua` | Change | `adventDoorState` returns `"missed"`; `AdventDoorArt.missed`; `AdventBoard.missedTint` |
| `src/shared/Localization.lua` | Change | keys below (en + de) |
| `src/client/AdventPanel.lua` | Change | missed state, `SPECIAL_DOORS` from config, `DoorMissed` error key |
| `src/client/DecorCratePanel.lua` | Change | "Limited" tag on Limited items |
| `tests/studio/Cases/AdventCalendar_Test.lua` | Change | rules and config tests |
| `tests/studio/Cases/AdventService_Test.lua` | Change | doors opened on their own day |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | missed state asserts |
| `tests/studio/Playtest/Steps/Advent.lua` | Change | step 71 rewritten for the new rules |

Do not touch `src/client/UiController.client.lua`, `src/client/ShopPanel.client.lua` or `src/server/` (no server file needs a change: `SaveSlotService.openAdventDoor` passes the error code through).

## Data and config
`GameConfig.Advent` (header comment: replace "missed doors until Dec 24" with "only today's door; a missed door lapses (owner 2026-12-03)"):
| Door | Old | New |
|---|---|---|
| 13 | `{ reputation = 300 }` | `{ cash = 4000, reputation = 350, decor = "AdventSnowman" }` |
| 16 | `{ decor = "AdventSnowman" }` | `{ reputation = 300 }` |
| 20 | `{ boostSeconds = 2400 }` | `{ cash = 5000, reputation = 450, decor = "AdventGingerbreadHut" }` |
| 21 | `{ decor = "AdventGingerbreadHut" }` | `{ boostSeconds = 2400 }` |
Doors 6 and 24 unchanged. Amounts PROVISIONAL (DECISION_LOG); the decor ids OWNER DECIDED in kind ("a decor item, Limited"), the pick PROVISIONAL.
- `SundayDoors = { 6, 13, 20 }` -- OWNER DECIDED 2026-12-03: Advent Sundays 2026 inside Dec 1-24 (1st Advent Nov 29 is before door 1)
- `SpecialDoors = { 6, 13, 20, 24 }` -- the Sunday doors plus Christmas Eve; badge on the board
- `Doors` comment: "specials Dec 6, 13, 20 (Advent Sundays) and Dec 24".
- Limited decor = every id in `Advent.DecorItems` (the 6 calendar-only items, never sold in the decor shop); no new config key.

## Steps
1. `AdventCalendar.open(advent, now, door)`: order of checks: `InvalidDoor` → `CalendarClosed` → `DoorLocked` (door > today) → `AlreadyClaimed` (bit set) → **new** `DoorMissed` (door < today). Then set the bit as today.
2. `AdventCalendar.view`: `claimable = if today > 0 and bit32.band(opened, doorBit(today)) == 0 then 1 else 0`. Other fields unchanged.
3. New `AdventCalendar.isLimitedDecor(id: unknown): boolean` → `type(id) == "string" and table.find(Config.DecorItems, id) ~= nil`. New `AdventCalendar.isSpecialDoor(door: number): boolean` → `table.find(Config.SpecialDoors, door) ~= nil`.
4. `UiTheme.adventDoorState(door, today, opened)`: opened bit → `"opened"`; `door == today` → `"ready"`; `door < today` → `"missed"`; else `"closed"` (today 0 keeps every unopened door `"closed"`). `UiTheme.AdventDoorArt.missed = "art_advent_door_closed"`. `UiTheme.AdventBoard.missedTint = { 150, 150, 150 }` (RGB multiplied onto the closed-door art).
5. `AdventPanel.lua`:
   - `SPECIAL_DOORS` built at load from `GameConfig.Advent.SpecialDoors` (set `{ [door] = true }`), replacing the literal `{ [6] = true, [24] = true }`.
   - `ERROR_KEYS.DoorMissed = "adventErrorMissed"`.
   - `renderDoors`: state `"missed"` → `stateKey "adventDoorMissed"`, colour `ROW`, `active = false`, no pulse. Art path: `art.Image` = content of `AdventDoorArt.missed`, `art.ImageColor3 = Color3.fromRGB(150, 150, 150)` (from `missedTint`); every other state sets `art.ImageColor3 = Color3.new(1, 1, 1)`. Fallback (no art): like locked (fill `ROW`, text shown).
6. `DecorCratePanel.buildCell(id)`: when `AdventCalendar.isLimitedDecor(id)`, add `local tag = textLabel(cell, "LimitedTag", localized("decorLimited"), UiTheme.TextSize.Small)`; `tag.BackgroundTransparency = 0`, `tag.BackgroundColor3 = UiKit.Colors.Red`, `tag.TextColor3 = UiKit.Colors.Cream`, `tag.Position = UDim2.fromOffset(4, 4)`, `tag.Size = UDim2.fromOffset(0, 20)`, `tag.AutomaticSize = Enum.AutomaticSize.X`, `tag.ZIndex` = picture ZIndex + 1, a `UICorner` of 6 px and a `UIPadding` of 6 px left/right. Require `AdventCalendar` from `Shared`.
7. Localization (en / de), changed or new:
| Key | en | de |
|---|---|---|
| `adventHint` (change) | `One door a day!` | `Ein Türchen pro Tag!` |
| `adventDoorMissed` (new) | `%d\nMissed` | `%d\nVerpasst` |
| `adventErrorMissed` (new) | `Missed! This door is gone.` | `Verpasst! Dieses Türchen ist weg.` |
| `adventGotDecor` (change) | `Door %d: Limited %s!` | `Türchen %d: %s (limitiert)!` |
| `adventGotSpecial` (change) | `Door %d: $%s, %d ★, Limited %s!` | `Türchen %d: %s $, %d ★, %s (limitiert)!` |
| `decorLimited` (new) | `Limited` | `Limitiert` |
Format arguments of the changed keys stay in the same order and count.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| AdventCalendar_Test | "rejects a future door and opens missed doors" → rename "rejects future and missed doors" | Dec 3 noon: door 4 `DoorLocked`; door 1 and 2 `DoorMissed`; door 3 ok, `opened` 4; then door 3 `AlreadyClaimed`; `view(nil, DEC_3_NOON).claimable` 1; after door 3 `claimable` 0 |
| AdventCalendar_Test | "opens each door once per year" | door 1 → door 3 everywhere (Dec 3): second open `AlreadyClaimed`; `{ year = 2025, opened = 4 }` opens door 3 again for 2026 with `opened` 4 |
| AdventCalendar_Test | "has 24 rising doors of five shapes" | `special = isSpecialDoor(door)` instead of `door == 6 or door == 24`; specials: cash, reputation > 0, boost 0, decor ~= nil, and cash and reputation strictly rising across the 4 specials |
| AdventCalendar_Test | new "Advent Sundays give Limited decor" | each `SundayDoors` d: `(daysFromCivil(2026,12,d) + 4) % 7 == 0` via `utcTime(2026,12,d,0) // 86400`; `rewardFor(d).decor` set and `isLimitedDecor` true; every `SundayDoors` id is in `SpecialDoors`; `isLimitedDecor("MarketGiftPile")` false, `isLimitedDecor(nil)` false |
| AdventService_Test | "opens today's door into the active save once" | door 1 → door 3: cash +750, `AdventOpened` 4, `AdventClaimable` 0; door 1 → `DoorMissed`, cash unchanged |
| AdventService_Test | "rejects a future door and closes after Dec 24" | unchanged (only error paths) |
| AdventService_Test | "pays each door once per player across two saves" | door 1 → door 3 (Dec 3); second save: door 3 `AlreadyClaimed`, then `env.now = DEC_3_NOON + 86400`, door 4 ok (boost 900 s, no reputation); back on save A reputation unchanged; mask 12 |
| AdventService_Test | "grants boost, decor and the specials" | each door at its own noon: door 4 (`DEC_3_NOON + 86400`) boost 900; door 5 (`+ 2 days`) wreath; door 6 (`DEC_6_NOON`) 3000/250/StarLantern; new: door 13 (`DEC_6_NOON + 7 days`) 4000/350/`AdventSnowman` and `decorInventory.AdventSnowman` 1; door 10 cap case at `DEC_10_NOON` unchanged |
| AdventService_Test | "refuses a concurrent open…" | doors 1, 2 → door 3 for both (inner gets `ClaimBusy`) |
| AdventService_Test | "reverts the door when the save refuses the grant" | door 1 → door 3, +750 |
| UiTheme_Test | existing advent door asserts | `(2, 3, 1)` → `"missed"`; add `(3, 3, 1)` → `"ready"`; `(1, 0, 0)` → `"closed"`; the art loop includes `"missed"` |
Unchanged: "refuses everything outside the window", "refuses bad payloads…", "validates the reward extras" (their codes come before the door rule). Expected count: the previous run's count + 1 (one new test); every other change edits existing tests.

## Playtest (Studio, via playtester)
Step 71 `ADVENT_CALENDAR` rewritten (keep its helpers, cleanup and `pcall` clears); header comment updated to these sub-steps:
1. Mask cleared, Dec 3 noon: `Open`, today 3, opened 0, claimable 1.
2. Door 4 `DoorLocked`, door 1 `DoorMissed`, cash unchanged both times; door 3 → +$750, reputation +0; opened 4, claimable 0; door 3 again `AlreadyClaimed`.
3. Dec 6 noon: claimable 1; doors 4 and 5 `DoorMissed`; door 6 → +$3000, +250, +1 `AdventStarLantern`.
4. `flush` + `rejoin`: cash, reputation, lantern count equal; Dec 6 again: opened 36 (bits 3 and 6), door 3 `AlreadyClaimed`.
5. Fresh save "Playtest Advent": door 6 `AlreadyClaimed`, cash unchanged; then `adventNow(DEC_3_NOON + 86400)` (Dec 4): door 4 → Cash Rush ≥ 890 s; back on save A: door 4 `AlreadyClaimed`; delete the save.
6. Dec 13 noon (`DEC_6_NOON + 7 * DAY_SECONDS`): door 13 → +$4000, +350, +1 `AdventSnowman` in `decorInventory`.
7. Dec 25: `Ended`, claimable 0, door 5 `CalendarClosed`.
Return text: "door 3 only on Dec 3, past doors missed, door 6 and 13 Sunday rewards, kept after rejoin, once across saves, closed on Dec 25".
Manual (desktop, after step 71 with `adventNow` Dec 6 noon and doors 3 and 6 set): the board shows doors 1-5 grey "missed", door 6 opened, 7-24 closed; doors 13 and 20 carry the special badge; the crate shows the red "Limited" tag on the Star Lantern cell and none on a Market item; `probe ""` 0.

## Acceptance
- Checks: `lune run tools/check.luau` PASS (expected count: previous + 1).
- `Advent.Open` for a door before the server's today returns `DoorMissed` with no grant and no bit set; today's door pays as before; future doors `DoorLocked`.
- `AdventClaimable` is 0 or 1; the HUD badge and the return panel show at most 1.
- Doors 6, 13 and 20 pay cash, reputation and one of the 6 Advent decor items; `decorInventory` gets +1 once.
- No schema change, no `src/server` diff, no change in `UiController.client.lua` or `ShopPanel.client.lua`.
- Studio step 71 PASS with the smoke run; manual board and crate reading recorded.

## Out of scope
- The centre-screen reveal animation (CM2-ADVREVEAL, owner-gated on the plugin choice, PC-35).
- Illustrated decor pictures and the Limited badge picture (CM2-DECOPICS, PC-36); the tag stays a text pill until then.
- A day boundary other than UTC midnight, a countdown to the next door, compensation for the 1st Advent (Nov 29) or for doors missed before this release (owner questions in the report).
- `OpenLimit` (stays 24 per 60 s; step 77 floods door 24).
