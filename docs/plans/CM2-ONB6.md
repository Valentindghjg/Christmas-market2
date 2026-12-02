# CM2-ONB6 — Welcome gift for ad joiners

Written by: `planner-high` (Opus 5.5, medium), 2026-12-02; amended the same day after PC-27. Pipeline: skill `cm2-task`.
Status: ready to implement (Amendment 1 below replaces the BLOCKED state). Ships with CM2-RC8 if done by the cut, Thu 2026-12-03.

## Goal
Players whose first join falls in the ad window get one cosmetic gift (our own decor; no cash, no boost) once per player, server-validated and idempotent, with a short "welcome gift" notice.

## Source of truth
- DECISION_LOG 2026-11-29 "repo cleanup first, then first-session onboarding overhaul" (campaign dates, idea 12, ruling 12); PC-27 answer and the gift item in DECISION_LOG (docs planner, 2026-12-02).
- PRODUCT_SPEC top bullet "Cleanup, then first-session onboarding" (0e). Backlog CM2-ONB6 (a)-(d), with (a) changed by Amendment 1.

## Implementer tier
Tier: L. Reason: grants an inventory item and writes a once-guard into the saved player profile (save data, inventory, cross-store atomicity).

## Check (c): does the booked campaign carry launch data? Result: NO
The Ads Manager campaign records goal, audience, credits and dates only; no launch data or deep link. `GetJoinData()` has no ad or referral field. So "ad joiners only" cannot be detected; the owner chose a time-window trigger (Amendment 1).

## Amendment 1 (2026-12-02): owner decision PC-27 = A
- OWNER DECIDED (PC-27 "a"): every player whose **first join** falls between **Fri 2026-12-04 21:00 CET and Sun 2026-12-06 21:00 CET** (server time) gets the gift once per player; cosmetic; no paid product.
- Gift item (planner pick, recorded in DECISION_LOG): the existing decor `AdventSnowman` ("Little Snowman"), one piece. No new model.
- `LaunchData` is not read. Backlog (a) "reads LaunchData" and (d) "simulated launch data" are replaced by the window trigger and a Studio first-join override.

### Rulings
1. **Time.** CET = UTC+1 in December (no daylight saving). Window = [2026-12-04 20:00 UTC, 2026-12-06 20:00 UTC) = [`1796414400`, `1796587200`): start inclusive, end exclusive. Stored as integer Unix seconds; compared with server `os.time()` values only; never `os.date`/`os.time(table)` (time zones differ between Roblox and Lune).
2. **First join** = the moment the player's profile is first created on the server: `profile.createdAt` (set by `SaveProfile.new` in `SaveSlotService:_openProfile` with `os.time`, real time, never the business clock). Every join since CM2-S1 opens the profile, so:
   - joined before the window (any game version since S1): `createdAt` < start → never eligible;
   - joined before S1 (legacy save migrated, `legacyState == "Done"`): never eligible, even if the profile is created inside the window (they played before);
   - first join in the window but first save activated after the end: still eligible (no claim deadline; the gift lands at the next save activation);
   - first join at or after the end: never.
3. **Once guard** per player (UserId), not per save: profile field `welcomeGiftAt` (integer Unix seconds of the grant; nil = not granted). Set in the profile `UpdateAsync` **before** the grant (atomic across servers), reverted only if the grant is refused (pattern of `AdventService:_open`). A crash between guard and grant loses the gift at most once, never pays it twice.
4. **Schema.** No version bump: optional nil-default field, like `tutorialOffered`, `advent`, `musicVolume` (profile stays v2, which RC8 ships). Older servers ignore unknown fields and keep them on write.
5. **Destination.** The decor goes into the save the player has active at grant time (`decorInventory`, via `grantReward`), whatever the role (Owner or Member), like Advent decor.
6. **Trigger point.** Each save activation (main `setActivationHandlers` callback) runs `welcomeGift:onActivated(userId)` in `task.spawn`. A non-eligible player costs no DataStore call (cached-profile check first). No remote; clients cannot request the gift.
7. **Notice.** Server-to-client toast through the existing `Notify` remote (`tell`), key `welcomeGiftToast`, sent once after a successful grant.
8. **Studio override** is the first-join time only (`setFirstJoinForTest`); while set it replaces `createdAt` and skips the legacy rule, so the owner's old Studio profile can be tested. Never set outside StudioTestService.
- **2026-12-02 (CM2-ONB6WIN):** the window moved with the ad to [1796587200, 1796889600) = [2026-12-06 20:00 UTC, 2026-12-10 08:00 UTC); values in this plan that name 1796414400/1796587200 are historical. Trigger, gift, once guard and eligibility unchanged.

## Skill checks
- Grant only on the server after the profile is loaded; guard write is one `UpdateAsync` that refuses when the guard is already set (no double grant on rejoin, server hop or two servers).
- The grant runs in the company critical section (`grantReward` → `_withSession`); revert the guard only on a refused grant.
- New profile field: `SaveProfile.validate` accepts nil or a whole number ≥ 0; anything else invalid; migrate leaves it nil.
- No new client remote; the notice is server-to-client via `Notify`, text via a `Localization.lua` key (en and de tables).
- Times as integers from server clocks only; no client time, no `os.date`.
- Every DataStore path wrapped (`_updateProfile` retries, `pcall` in the service); failures warn, never throw into the activation handler.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/WelcomeGift.lua` | New | Pure window, guard and eligibility functions |
| `src/shared/GameConfig.lua` | Change | `GameConfig.WelcomeGift` |
| `src/shared/SaveProfile.lua` | Change | validate `welcomeGiftAt` |
| `src/server/Services/SaveSlotService.lua` | Change | `welcomeGiftOf`, `markWelcomeGift`, `revertWelcomeGift`, `setWelcomeGiftForTest` |
| `src/server/Services/CompanyQuests.lua` | Change | `REWARD_KINDS.WelcomeGift = true` |
| `src/server/Services/WelcomeGiftService.lua` | New | The grant flow |
| `src/server/main.server.lua` | Change | Construct, hook activation, StudioTest context |
| `src/server/Services/StudioTestService.lua` | Change | 3 commands |
| `src/shared/Localization.lua` | Change | `welcomeGiftToast` (en, de) |
| `tests/studio/Cases/WelcomeGift_Test.lua` | New | Pure tests |
| `tests/studio/Cases/WelcomeGiftService_Test.lua` | New | Service tests over fake stores |
| `tests/studio/Cases/SaveProfile_Test.lua` | Change | Field validation tests |
| `tests/studio/Playtest/Steps/WelcomeGift.lua`, `RunPlaytest.lua`, `tests/studio/Cases/Playtest_Test.lua` | New/Change | Runner step 87 |
| `docs/PROGRESS.md` | Change | Result entry |

## Data and config
```lua
-- Welcome gift (CM2-ONB6, docs/plans/CM2-ONB6.md, shared/WelcomeGift.lua): one cosmetic decor for
-- players whose profile was created inside the ad window. Times: server UTC Unix seconds.
GameConfig.WelcomeGift = {
	StartUtc = 1796414400, -- OWNER DECIDED (PC-27): Fri 2026-12-04 21:00 CET = 20:00 UTC, inclusive
	EndUtc = 1796587200, -- OWNER DECIDED (PC-27): Sun 2026-12-06 21:00 CET = 20:00 UTC, exclusive
	DecorId = "AdventSnowman", -- planner pick (DECISION_LOG); must be in GameConfig.Advent.DecorItems
	NoticeKey = "welcomeGiftToast",
}
```
Place it right after `GameConfig.Advent`. Profile field: `welcomeGiftAt: number?` (whole, ≥ 0). Strings: en `welcomeGiftToast = "Welcome gift: a Little Snowman for your lot!"`, de `welcomeGiftToast = "Willkommensgeschenk: ein kleiner Schneemann für deinen Stand!"`.

## Steps
1. `src/shared/WelcomeGift.lua` (`--!strict`, requires GameConfig only):
   - `WelcomeGift.inWindow(at: unknown): boolean`: whole number and `StartUtc <= at < EndUtc`.
   - `WelcomeGift.isGuard(value: unknown): boolean`: nil, or a whole finite number ≥ 0.
   - `WelcomeGift.isEligible(facts: any, firstJoinOverride: number?): (boolean, string?)`. `facts` has `createdAt`, `legacyState`, `welcomeGiftAt` (a profile works). Order: not a table → `(false, "NotEligible")`; `welcomeGiftAt ~= nil` → `(false, "AlreadyGranted")`; override given → `(inWindow(override), "NotEligible" if false)`; `legacyState == "Done"` → `(false, "NotEligible")`; else `inWindow(createdAt)`, `"NotEligible"` if false. Returns `(true, nil)` when eligible.
2. `SaveProfile.validate`: after the `summaryBackfill` check, `if not WelcomeGift.isGuard(profile.welcomeGiftAt) then return false end` with the comment `-- CM2-ONB6: nil = not granted (no version bump)`. `SaveProfile.new` and `migrate` unchanged.
3. `SaveSlotService` (new section `-- Welcome gift (CM2-ONB6)` after the Advent section):
   - `welcomeGiftOf(userId): (boolean, any?)`: cached profile → `(true, {createdAt, legacyState, welcomeGiftAt})` copy; else `(false, nil)`.
   - `markWelcomeGift(userId, now: number, firstJoinOverride: number?): (number?, string?)`: `_updateProfile` transform: `storedProfile(stored)`; `WelcomeGift.isEligible(current, firstJoinOverride)` false → `return nil, false, code`; else `current.welcomeGiftAt = now; return current, true`. Returns `(now, nil)` or `(nil, code)`.
   - `revertWelcomeGift(userId, at: number): boolean`: clears the field only while it equals `at` (else no write); true when the store answered.
   - `setWelcomeGiftForTest(userId, at: number?): boolean`: writes the field (nil clears), Studio instrument only.
4. `CompanyQuests.lua`: `REWARD_KINDS = { DailyReward = true, AdventReward = true, WelcomeGift = true }`; update the header comment. No other change (decor whitelist already covers `AdventSnowman`).
5. `src/server/Services/WelcomeGiftService.lua` (`--!strict`, headless deps like AdventService):
   - `WelcomeGiftService.new(deps)`; deps: `saveSlots`, `companies`, `clock` (main passes `os.time`, real time), `notify(userId, key)`. Fields `_busy = {}`, `_firstJoinOverride = nil`.
   - `tryGrant(userId): (boolean, string?)`: `_busy[userId]` → `(false, "GiftBusy")`; set busy; `pcall(self._grant, self, userId)`; clear busy; pcall error → warn `[ChristmasMarket2] welcome gift failed for %d: %s`, `(false, "InternalError")`.
   - `_grant`: (a) `saveSlots:welcomeGiftOf` not open → `"ProfileUnavailable"`; (b) `WelcomeGift.isEligible(facts, override)` false → its code (no write); (c) `companyId = saveSlots:activeCompanyId(userId)`; nil or `not companies:isAvailable(companyId)` → `"NoActiveSave"`; (d) `at, code = saveSlots:markWelcomeGift(userId, clock(), override)`; nil → `(false, code or "ProfileUnavailable")`; (e) if `activeCompanyId` still equals `companyId`, `companies:grantReward(companyId, userId, "WelcomeGift", 0, 0, { decorId = Config.DecorId })`, else result `"CompanyUnavailable"`; (f) refused → `revertWelcomeGift(userId, at)`; on false warn `[ChristmasMarket2] welcome gift lost for %d: %s`; return `(false, result)`; (g) granted → `notify(userId, Config.NoticeKey)`; `(true, nil)`.
   - `onActivated(userId)`: calls `tryGrant`, ignores the result.
   - `setFirstJoinForTest(at: number?)`: Studio instrument only.
6. `main.server.lua`: require WelcomeGiftService; construct after `advent` with `saveSlots`, `companies`, `clock = os.time`, `notify = function(userId, key) local player = Players:GetPlayerByUserId(userId); if player then tell(player, key) end end`. In the `setActivationHandlers` activation callback, after `player:SetAttribute("CompanyReady", true)`: `task.spawn(function() welcomeGift:onActivated(userId) end)` (inside the `if player then` block). Add `welcomeGift = welcomeGift` to the StudioTestService context next to `advent = advent`.
7. `StudioTestService` commands (after `adventSet`, same argument checks and `failure("BadArgument")`):
   - `welcomeGiftFirstJoin {at}` (whole 0..2^53) or `{clear = true}` → `context.welcomeGift:setFirstJoinForTest(at)`; `success(true)`.
   - `welcomeGiftClear {userId}` → `saveSlots:setWelcomeGiftForTest(userId, nil)`; `success(written)`.
   - `welcomeGiftTry {userId}` → `local granted, code = context.welcomeGift:tryGrant(userId)`; `success({ granted = granted, code = code })`.
8. Localization: add `welcomeGiftToast` to the en and de tables next to the Advent decor names.
9. Runner step `87 WELCOME_GIFT` (full mode, needs 03) in `Steps/WelcomeGift.lua`, installed after `"Storm"` in `RunPlaytest.lua`; header comment in the style of `Steps/Advent.lua`. Sub-steps: (1) `welcomeGiftClear`, `welcomeGiftFirstJoin {at = 1796414400}`, `flush` + `rejoin` → within 10 s the active save's `decorInventory.AdventSnowman` is +1, cash and reputation unchanged; (2) `welcomeGiftTry` → `{granted = false, code = "AlreadyGranted"}`, count unchanged; (3) `flush` + `rejoin` → count unchanged after 5 s; (4) `welcomeGiftClear`, `welcomeGiftFirstJoin {at = 1796587200}` → `welcomeGiftTry` `NotEligible`; `{at = 1796414399}` → `NotEligible`; count unchanged; (5) always: `welcomeGiftFirstJoin {clear = true}` and `welcomeGiftClear`. Update `Playtest_Test` wherever it lists the full-mode step IDs.
10. `docs/PROGRESS.md`: entry with test count and Studio result.

## Tests (headless, `lune run tools/check.luau`)
Baseline 1051. New `t.test` cases (22), expected **1073/1073**:
| File | Cases |
|---|---|
| WelcomeGift_Test (8) | window constants equal `AdventCalendar.utcTime(2026,12,4,20)` and `(2026,12,6,20)`; start inclusive; end exclusive and end−1 eligible; start−1 not; legacy `Done` not, `None` yes; `welcomeGiftAt` set → `AlreadyGranted`; override in window grants with `createdAt` outside and with legacy `Done`; `isGuard` (nil, 0, int ok; −1, 1.5, "x", NaN, inf no) |
| SaveProfile_Test (3) | v2 profile without the field validates; bad `welcomeGiftAt` (−1, 1.5, "x") fails; `migrate` v1→v2 leaves it nil and validates |
| WelcomeGiftService_Test (10), setup like `AdventService_Test` (fake stores; profile `createdAt` from the fake clock) | eligible grant: `AdventSnowman` +1, cash/reputation unchanged, history `{kind="WelcomeGift", amount=0}`, guard set, notify once with `welcomeGiftToast`; second try `AlreadyGranted`, no write, no notify; new service + reopened profile (rejoin/other server) no second grant; profile created before window `NotEligible` with zero profile writes; created at end `NotEligible`; legacy `Done` `NotEligible`; no active save `NoActiveSave` with guard unset, then after play grants once; refused grant (company made unavailable between mark and grant via a stub) reverts the guard, the next try grants once; `GiftBusy` while in flight; override set/cleared changes eligibility |
| CompanyStateService or AdventService_Test (1) | `grantReward(..., "WelcomeGift", 0, 0, {decorId="AdventSnowman"})` ok; `"Bogus"` kind still `InvalidReward` |
If the harness counts differently, the implementer reports the real count; every new case must pass.

## Playtest (Studio, via playtester)
**Studio now: yes** (grants and save data, `cm2-task` step 3). Studio in Edit mode with Rojo synced first.
1. `runPlaytest {mode="full", only={"87"}}` (with its need 03) PASS: covers the activation trigger, once guard across rejoin, window edges.
2. `runPlaytest {mode="smoke"}` PASS.
3. Visual readings, **to the queue "Studio-Test ausstehend"** (they block nothing here): the `welcomeGiftToast` text in full, not cut, on desktop (needs PC-22, viewport 1x1, open) and on a phone (needs PC-14, open).

## Acceptance
- (a') Server-only grant of one `AdventSnowman` into the active save, once per player via `welcomeGiftAt`, only for profiles created in [1796414400, 1796587200) and not legacy `Done`; no cash, no boost, no remote.
- (b) `welcomeGiftToast` notice once per grant; nothing for ineligible players.
- (d') Headless 1073/1073 (or the reported real count, all green); Studio steps 1-2 PASS; step 3 queued.
- Pre-window and pre-S1 players never get it; a refused grant leaves the guard clear.

## Out of scope
Cash, boosts or paid products; reading `LaunchData` or any ad attribution; new models; notifications (ONB5); changing PRODUCT_SPEC, DECISION_LOG or the backlog (other planner).
