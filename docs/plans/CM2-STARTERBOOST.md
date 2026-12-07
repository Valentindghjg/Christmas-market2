# CM2-STARTERBOOST — 30 min Cash Rush (x2) free, once per player

Written by: `planner-high`. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports.
Base: `main` after CM2-HOTFIX4 and CM2-HOTFIX5. Freeze exception (base chat 2026-12-07): hotfix-style, straight to `main` after Studio PASS, may go live during the ad.

## Goal
Every player, new or existing, gets 30 minutes of Cash Rush (x2 cash) once per player, on the first save activation of a save they own. A toast says "x2 Cash for 30 min – welcome!" and the BOOSTHUD chip shows the countdown.

## Source of truth
Owner 2026-12-07 (verbatim in DECISION_LOG 2026-12-07 "retention: starter Cash Rush and rewarded ads"), base-chat rulings there; PRODUCT_SPEC Frame bullet "Retention 2026-12-07". Patterns: `WelcomeGiftService` (server-only activation hook, profile guard, revert), `CommunityBoostService` (Cash Rush via `grantReward` with `boostSeconds`, `BoostFull` before the guard), CM2-BOOSTHUD (`CashRushLeft`).

## Implementer tier
Tier: L. Reason: money (Cash Rush grant), a profile guard written in `UpdateAsync`, cross-server idempotency.

## Skill checks
1. server-data: the guard is written in `_updateProfile` (UpdateAsync) before the grant; a refused grant reverts exactly this write (`at` compare); a failed revert only warns (lost at most once, never paid twice).
2. data: optional profile field, whole finite number ≥ 0 or nil, validated in `SaveProfile.validate`; no version bump; old builds keep unknown profile fields (whole-profile UpdateAsync).
3. security: no remote and no client input; the grant is triggered only by the server's own activation path; only real `Player`s (the hook sits inside `if player then`).
4. security: owner role only (`memberRole == "Owner"`), so alt accounts cannot pour starter boosts into a friend's save.
5. networking: none added; the toast goes through the existing `tell` Notify path.
6. localization: one key in `en` and `de`; toast class ≤ 5 words.
7. luau: `--!strict`; engine calls injected; the grant runs in `pcall` with an in-flight guard per user.

## Guard placement (decision)
On the **player profile** (`profile.starterBoostAt`), not on the save. Cash Rush lives on the save (`purchases.boosts.CashX2`), but a save guard would pay again for every new save. The profile is one record per user across all saves and servers, so "once per player" holds; deleting or creating saves cannot farm it. Same placement as `welcomeGiftAt` and `communityBoostAt`. The 30 minutes land on the save that was active at the grant and stay there (they tick only while that save is played, CM2-BOOSTHUD).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `StarterBoost` block after `WelcomeGift` |
| `src/shared/SaveProfile.lua` | Change | guard validation |
| `src/server/Services/SaveSlotService.lua` | Change | guard read, mark, revert, test setter |
| `src/server/Services/CompanyQuests.lua` | Change | reward kind `StarterBoost` |
| `src/server/Services/StarterBoostService.lua` | New | grant service |
| `src/server/main.server.lua` | Change | wiring, activation hook, StudioTest context |
| `src/server/Services/StudioTestService.lua` | Change | 2 commands |
| `src/shared/Localization.lua` | Change | `starterBoostToast` en + de |
| `tests/headless/run.luau` | Change | register `StarterBoostService` |
| `tests/studio/Cases/StarterBoostService_Test.lua` | New | headless tests |
| `tests/studio/Cases/SaveProfile_Test.lua`, `Localization_Test.lua` | Change | guard test; toast class |
| `tests/studio/Playtest/Steps/StarterBoost.lua` | New | runner step 119 |
| `tests/studio/Playtest/RunPlaytest.lua` | Change | install line, last in the list |

## Data and config
- `GameConfig.StarterBoost = { Enabled = true, BoostSeconds = 1800, NoticeKey = "starterBoostToast" }`. Comments: `Enabled` "kill switch, false = no grants"; `BoostSeconds` "OWNER DECIDED 2026-12-07: x2 cash for 30 minutes".
- Profile field `starterBoostAt`: nil = not granted, else whole `os.time()` seconds of the grant. No version bump.
- Grant: `companies:grantReward(companyId, userId, "StarterBoost", 0, 0, { boostSeconds = 1800 })` on the active save; adds to `purchases.boosts.CashX2`, clamped at `ShopConfig.BoostCapSeconds` (21600). `cashMultiplier` unchanged: with Golden Till x4, like COMMBOOST and bought Cash Rush.
- No player attribute of its own; the chip reads `CashRushLeft`, which `refreshBoostAttributes` (main.server.lua, every 1 s) already mirrors from the active save.

## Steps
1. **GameConfig**: add the block above after `GameConfig.WelcomeGift`.
2. **SaveProfile.validate**, after the `communityBoostAt` check: `if not WelcomeGift.isGuard(profile.starterBoostAt) then return false end`, comment `-- CM2-STARTERBOOST: nil = not granted (no version bump)`.
3. **SaveSlotService**, new section "Starter boost (CM2-STARTERBOOST)" after the community-boost section, same style:
   - `starterBoostOf(userId): (boolean, number?)` from the cached profile (false, nil without one).
   - `markStarterBoost(userId, now): (number?, string?)`: in `_updateProfile`; stored non-nil → `(nil, "AlreadyGranted")`; else sets `now`.
   - `revertStarterBoost(userId, at): boolean`: clears only while the field equals `at`.
   - `setStarterBoostForTest(userId, at: number?): boolean`.
4. **CompanyQuests**: `REWARD_KINDS.StarterBoost = true`.
5. **StarterBoostService.lua** (header comment states the grant order, as WelcomeGiftService). `new(deps)`: `saveSlots`, `companies`, `clock` (os.time), `notify(userId, key)`; `_busy = {}`.
   `_grant(userId): (boolean, string?)`, first failure wins, each returns `(false, code)`:
   1. `not Config.Enabled` → `Disabled`.
   2. `starterBoostOf`: not open → `ProfileUnavailable`; non-nil → `AlreadyGranted` (no DataStore call).
   3. `companyId = saveSlots:activeCompanyId(userId)`; nil or `not companies:isAvailable(companyId)` → `NoActiveSave`.
   4. `companies:memberRole(companyId, userId) ~= "Owner"` → `NotOwner`.
   5. `current = companies:boostSeconds(companyId)`; nil → `NoActiveSave`; `current + Config.BoostSeconds > ShopConfig.BoostCapSeconds` → `BoostFull` (before the guard: not wasted, retried on a later activation).
   6. `at, err = saveSlots:markStarterBoost(userId, clock())`; nil → `err or "ProfileUnavailable"`.
   7. If `activeCompanyId(userId) == companyId`: `grantReward(...)` as in Data; else result `NoActiveSave`.
   8. Refused → `revertStarterBoost(userId, at)`; on false warn `"[ChristmasMarket2] starter boost lost for %d: %s"`; return `(false, result)`.
   9. Success: `notify(userId, Config.NoticeKey)`; return `(true, nil)`.
   - `tryGrant(userId)`: `_busy` → `GrantBusy`; `pcall(_grant)`; pcall error warns `"[ChristmasMarket2] starter boost failed for %d: %s"` and returns `InternalError`.
   - `onActivated(userId)`: `self:tryGrant(userId)`, result ignored.
6. **main.server.lua**: require `StarterBoostService`; build `starterBoost` right after `communityBoost` with `clock = os.time` and the same `notify` function as `welcomeGift` (`tell(player, key)`). In the activation callback change the CM2-ONB6 spawn to run both in order (no concurrent profile writes):
   ```lua
   task.spawn(function()
   	welcomeGift:onActivated(userId)
   	starterBoost:onActivated(userId) -- CM2-STARTERBOOST
   end)
   ```
   Add `starterBoost = starterBoost` to the StudioTestService context after `communityBoost`.
7. **StudioTestService** (after `communityClear`):
   - `starterBoostSet({userId, at?})`: `at` nil or `isWhole(at, 0, 2^53)`, else `BadArgument`; `success(saveSlots:setStarterBoostForTest(userId, at))`.
   - `starterBoostTry({userId})`: `granted, code = context.starterBoost:tryGrant(userId)`; `success({ granted = granted, code = code })`.
8. **Localization**, after `welcomeGiftToast` in both tables:

   | Key | en | de |
   |---|---|---|
   | starterBoostToast | "x2 Cash for 30 min – welcome!" | "x2 Geld für 30 Min. – willkommen!" |

   The dash is U+2013, as in `questErrorLocked`. Words: en 5, de 5. Add `starterBoostToast = true, -- CM2-STARTERBOOST` to `TOAST_KEYS` in `Localization_Test`.
9. **Runner**: `Steps/StarterBoost.lua` (header in the style of `Steps/BoostHud.lua`), installed in `RunPlaytest.lua` as `"StarterBoost", -- CM2-STARTERBOOST (step 119)` appended as the last entry of the installer list (after whatever HOTFIX4, EVENTVIP and TUTDROP added).

## Active save not loaded when the grant fires
The only trigger is the save-activation callback in `main.server.lua`, after `CompanyReady = true`, so a save is normally loaded. If it is not (no active save, an unhealthy or degraded session, a save switch mid-grant, or the profile not cached), steps 2-3 or 7 refuse **before or with a revert of** the guard: nothing is paid and `starterBoostAt` stays nil. The grant is retried on the next activation (next join or save switch). The same holds for `NotOwner` (playing only a friend's save) and `BoostFull`. A DataStore error in `markStarterBoost` also leaves nil. Never paid twice: the UpdateAsync mark is the single atomic gate across servers.

## Existing players
No migration: every profile without `starterBoostAt` (all live players today) is granted once on their next activation of an own save. Players in the 2026-12-06/10 welcome window get both the snowman and the boost, one after the other.

## BOOSTHUD interplay
No client change. Within ≤ 1 s of the grant, `refreshBoostAttributes` sets `CashRushLeft` to the active save's `CashX2` (1800 plus any bought Cash Rush, one timer), and `BoostChip_CashX2` shows "x2 Cash" with the countdown; it counts down only while that save is played and hides at 0. The toast and the chip appear together; the chip hides while the phone tutorial bar is docked (BOOSTHUD `visible`), the toast does not.

## Tests (headless)
`StarterBoostService_Test.lua`, setup as `CommunityBoostService_Test` (fake stores, `PersistenceService`, `CompanyStateService`, `SaveSlotService`, `play` flag), `notify` records `(userId, key)`, helpers `rush`, `guard` (cached) and `storedGuard` (fake store record).
| Test name | Asserts |
|---|---|
| grants once with a toast | `tryGrant` true; rush 0 → 1800; guard and storedGuard = clock; notify once with `starterBoostToast` |
| second try is AlreadyGranted | second `tryGrant` (false, `AlreadyGranted`); rush 1800; notify count 1 |
| no farming across saves | grant on save A; create and play save B: `AlreadyGranted`, B rush 0 |
| second server | storedGuard set in the fake store, cache nil: (false, `AlreadyGranted`) from the mark, rush 0 |
| no active save keeps the guard clear | `play=false`: `NoActiveSave`, guard nil; then play: granted once |
| cap | rush cap-1000 → `BoostFull`, guard nil; rush cap-1800 → granted, rush = cap |
| owner only | member entry set to "Member": `NotOwner`, guard nil, rush 0 |
| refused grant reverts | stub `env.companies.memberRole = function() return "Owner" end` and remove the member entry (as COMMBOOST "revert"): `Forbidden`, guard nil, storedGuard nil, rush 0; restore the entry, drop the stub: next try grants once |
| disabled and busy | `Config.Enabled = false` (restored after) → `Disabled`; `_busy[USER] = true` → `GrantBusy`; both write nothing |

`SaveProfile_Test`: "starterBoostAt guard": valid with nil and 1796600000; invalid with -1, 1.5 and "x".

## Playtest (Studio, via playtester)
Required now (money and save). Smoke run, then step `119 STARTER_BOOST` (needs `{ "03" }`; R = the real player on his own save):
1. `shopSetBoost {R, 0}`, `starterBoostSet {userId=R}` → written true. `starterBoostTry {R}` → granted true; within 3 s `CashRushLeft` in 1795..1800 and `snap(R).purchases.boosts.CashX2` in 1795..1800.
2. `starterBoostTry {R}` again → granted false, code `AlreadyGranted`; CashX2 ≤ 1800.
3. `starterBoostSet {R}`, `shopSetBoost {R, BoostCapSeconds - 1000}`, `starterBoostTry` → `BoostFull`; CashX2 in 20595..20600. `shopSetBoost {R, 0}`, `starterBoostTry` → granted true (guard was not used up).
4. `shopSetBoost {R, 0}`, `starterBoostSet {R}`, `rejoin(R.userId)` → within 10 s CashRushLeft in 1790..1800; then `starterBoostTry` → `AlreadyGranted` (the activation hook granted).
5. Cleanup (pcall, also on failure): `shopSetBoost {R, 0}`, `starterBoostSet {R, at = os.time()}` (later rejoins in the run never grant).
- Playtester, by eye or MCP after part 4: toast "x2 Cash for 30 min – welcome!" shown once; `BoostChip_CashX2` visible with "30:00"/"29:5x". F9: no errors from StarterBoostService.
- Runner safety: preflight (step 03) already runs `shopClearBoosts`, so the first Studio session's real grant on R does not reach the sales steps; the shadow player never gets one (no `Player`).

## Acceptance
- `lune run tools/check.luau` CHECK PASS; count = post-HOTFIX5 baseline + 10 (9 service + 1 SaveProfile). ui_scan 0.
- Once per player across saves and servers; existing players get it on next activation; toast via Localization; chip via `CashRushLeft`; owner saves only.
- Step 119 parts 1-5 PASS; full run not required (no runner core change), smoke 13/13.

## Out of scope
Rewarded ads (CM2-REWARDADS, later). Any UI change, a new attribute, a remote. A grant for players who only play a friend's save. Changing Golden Till stacking.

## Amendment 1 (2026-12-07, planner-high): owner saves only; toasts one after the other
Base-chat conditions (binding). Steps 1-4 stay as implemented; everything not named here stays.

1. **Owner saves only.** Step 5.4 (`NotOwner` before `markStarterBoost`) already covers it: a friend's save never uses up the guard. The boost comes on the first activation of an own save. Test row "owner only" gets one more assert: then play an own save of USER → granted once, rush 1800 there (no new test).
2. **No overlapping toasts (option A, server only).** The client toast has no queue (`showToast`, `WorldLabels.client.lua` ~730-755, 3 s, replaces the current one). The grant stays immediate (chip ≤ 1 s); only its toast waits when the snowman toast was sent in the same activation.
   - `GameConfig.StarterBoost.ToastGapSeconds = 3.5` (PROVISIONAL: > the 3 s toast).
   - StarterBoostService dep `delay(seconds: number, fn: () -> ())`; main passes `task.delay`.
   - `tryGrant(userId, afterToast: boolean?)` and `onActivated(userId, afterToast: boolean?)`; `_grant` gets `afterToast`. Step 5.9 becomes: if `afterToast` then `self._delay(Config.ToastGapSeconds, function() self._notify(userId, Config.NoticeKey) end)` else `self._notify(...)` at once. The `notify` wrapper already skips a player who left.
   - main.server.lua activation spawn (step 6) becomes:
     ```lua
     task.spawn(function()
     	local gifted = welcomeGift:tryGrant(userId)
     	starterBoost:onActivated(userId, gifted == true) -- CM2-STARTERBOOST
     end)
     ```
     `WelcomeGiftService` is unchanged (`tryGrant` already returns `granted`).
   - `starterBoostTry` (StudioTestService) passes no `afterToast`.
3. **Tests** (+2, StarterBoostService_Test; setup's `delay` records `{seconds, fn}` and does not run it):
   | Test name | Asserts |
   |---|---|
   | toast waits for the snowman toast | `tryGrant(USER, true)` true; rush 1800 at once; notify count 0; one recorded delay of 3.5; run its fn → notify once with `starterBoostToast` |
   | no gift, no wait | `tryGrant(USER, false)` → notify once at once; no delay recorded |
   Acceptance count: post-HOTFIX5 baseline + 12.
4. **Step 119, by eye (playtester), new part 4b** after part 4: `welcomeGiftFirstJoin {at = GameConfig.WelcomeGift.StartUtc}`, `welcomeGiftClear {R}`, `starterBoostSet {R}`, `shopSetBoost {R, 0}`, `rejoin(R.userId)`. Expect: the snowman toast first; the chip within ~1 s; the boost toast only after the snowman toast is gone (~3.5 s); never both at once. Cleanup adds `welcomeGiftFirstJoin {clear = true}` (the snowman stays in the test save's decor, harmless).

## Amendment 2 (2026-12-07, planner-high): Part B, hidden newcomer x2 for the first 10 minutes
Owner, verbatim: "lass uns am anfang auch versteckt den geld multiplikator in den ersten 10 min verdoppeln also den normalen darauf kommen dann noch die anderen multiplikatoren je nachdem was man dich holt". Base-chat rulings binding (DECISION_LOG 2026-12-07 retention entry). Its **own commit** in this task, after Part A; may go live during the ad. Tier stays L (money). Over the 3 KB amendment budget: it is a second feature, settled here instead of a new plan by the base chat's order.

**Rule.** Sale money x2 while the player's profile has played < 600 s in loaded saves they own. Hidden: no chip, toast, text or attribute. Server only.

**Who is new (no bump).** Only profiles created by this build: `SaveSlotService.lua:216` (`local fresh = SaveProfile.new(userId, now)`, the `stored == nil` branch) adds `fresh.newcomerSeconds = 0`. Every existing profile has nil and never gets it (no retro grant). Also never when `legacyState == "Done"` (migrated legacy player, as `WelcomeGift.lua:53`). `SaveProfile.new` (SaveProfile.lua:33) stays unchanged.

**Config.** `GameConfig.NewcomerBoost = { Enabled = true, Seconds = 600, CashMultiplier = 2, FlushEverySeconds = 60 }` (Seconds and x2 OWNER DECIDED 2026-12-07; flush PROVISIONAL).

**Files (B).** `GameConfig.lua`; `SaveProfile.lua` (validate); `SaveSlotService.lua` (init, read, flush, test setter); `CompanyPurchases.lua` (multiplier, flag); new `src/server/Services/NewcomerBoostService.lua`; `main.server.lua`; `StudioTestService.lua`; `tests/headless/run.luau`; new `tests/studio/Cases/NewcomerBoostService_Test.lua`; `SaveProfile_Test.lua`; `Steps/StarterBoost.lua` (step 119b).

**Steps (B).**
1. `SaveProfile.validate`, after the `starterBoostAt` check: `newcomerSeconds` is nil or a whole number in 0..600 (`WelcomeGift.isGuard(x) and (x == nil or x <= GameConfig.NewcomerBoost.Seconds)`); comment `-- CM2-STARTERBOOST B: nil = not a newcomer (no version bump)`.
2. **SaveSlotService** (section "Newcomer boost"):
   - `newcomerOf(userId): (boolean, number?)` from the cached profile: (false, nil) without one; second value nil when the field is nil or `legacyState == "Done"`.
   - `flushNewcomer(userId, seconds: number): boolean` in `_updateProfile`: stored field not a number → `return current, false` (never creates it); else `current.newcomerSeconds = math.min(Seconds, math.max(stored, math.floor(seconds)))`, write only if it grew. Monotonic, so retries, duplicates and stale caches are safe. True when the store answered.
   - `setNewcomerForTest(userId, seconds: number?): boolean` writes the field (nil clears).
3. **CompanyPurchases.lua:101-103** `cashMultiplierOf` becomes `Purchases.cashMultiplier(state, self:perksOf(companyId)) * (if self._newcomer ~= nil and self._newcomer[companyId] then GameConfig.NewcomerBoost.CashMultiplier else 1)`. Plus `setNewcomer(companyId, on: boolean)` (runtime table `_newcomer`, nil when off) and `newcomerOn(companyId): boolean`. Hook points: `CompanyStateService.lua:1685` (NPC sale) and `:1833` (instant visit) pass it to `CustomerSimulationService.completeVisit`, which pays the `SaleBonus` at `CustomerSimulationService.lua:132-140` (`paidPrice * (m - 1)`). So it multiplies Golden Till, Cash Rush (incl. the starter boost), rebirth, storm and VIP: starter boost + newcomer = x4.
4. **NewcomerBoostService** deps `saveSlots`, `companies`, `userIds(): {number}` (real `Players` only), `defer(fn)` (main: `task.spawn`; tests: run at once). Runtime `_seconds[userId]` (counted, lazily from `newcomerOf`; `false` = not a newcomer), `_company[userId]` (save it switched on).
   - `_eligibleCompany(userId): string?`: `Enabled`, active company, `isAvailable`, `memberRole == "Owner"`, counted < Seconds; else nil.
   - `refresh(userId)`: target = `_eligibleCompany`; if `_company[userId]` ≠ target, `setNewcomer(old, false)`; if target, `setNewcomer(target, true)`; store it.
   - `tick(seconds)`: for each `userIds()`: if `_eligibleCompany` then counted = min(Seconds, counted + seconds); when `counted // FlushEverySeconds` grew or counted == Seconds → `defer(flushNewcomer(userId, counted))`; then `refresh(userId)` (switches off on the tick that reaches 600). Returns `(true, n, 0)` for `every`.
   - `forgetUser(userId)`: flush (yields) if counted is a number, `setNewcomer(company, false)`, clear runtime. `flushAll()` flushes every counted user.
5. **main.server.lua:** build `newcomer` after `starterBoost`. `every(ShopConfig.BoostTickSeconds, "newcomer", function() return newcomer:tick(ShopConfig.BoostTickSeconds) end)` next to the boosts block (~1441); play time = server ticks in a healthy owned session (no offline time). In the activation spawn, first line: `newcomer:refresh(userId)` (x2 at once, no 5 s gap). PlayerRemoving: `newcomer:forgetUser(player.UserId)` **before** `saveSlots:leave` (~1935, the profile cache is dropped there). BindToClose: `pcall(newcomer.flushAll, newcomer)` before the pending-save wait loop (~2202). Context: `newcomer = newcomer`.
   - Write load: at most one profile UpdateAsync per player per 60 s, 10 in total per newcomer; a crash loses ≤ 60 s of count (that many extra seconds of x2, never less).
6. **StudioTestService:** `newcomerSet({userId, seconds?})` (nil or whole 0..600): `setNewcomerForTest`, then `newcomer:forgetUser`-style runtime reset without flush (`newcomer:resetForTest(userId)` clears `_seconds`/`_company` and the flag) and `refresh`; `newcomerState({userId})` → `{ counted, on = companies:newcomerOn(activeCompanyId) }`.

**Tests (B)** `NewcomerBoostService_Test` (setup as StarterBoostService_Test; a new profile is opened fresh, so it carries 0):
| Test name | Asserts |
|---|---|
| new profile is a newcomer, old is not | fresh profile field 0; field set to nil → `refresh` leaves the flag off; `legacyState = "Done"` → off |
| ends after 600 s of play | after `refresh` on; 119 × `tick(5)` still on (595); 120th off; `cashMultiplierOf` 2 → 1; stored field 600 |
| stacks multiplicatively | flag on: multiplier 2; + Cash Rush 1800 → 4; + `perks.cashX2` → 8; flag off with both → 4 |
| owner only, loaded save only | member role "Member" or no active save: ticks do not count, flag off |
| a new save does not reset | count 300 on save A, play new save B: counted 300, flag on B, off on A |
| flush is monotonic | stored 300: flush 240 → 300, flush 360 → 360, flush 900 → 600; stored nil → stays nil |
| leave flushes | count 125, `forgetUser` → stored 125, flag off |
`SaveProfile_Test` "newcomerSeconds guard": valid nil, 0, 600; invalid -1, 1.5, 601. Acceptance count: + 8 more (Part A + B = baseline + 20).

**Step 119b NEWCOMER_X2** (needs `{ "119" }`, same file; R on his own save; cleanup in pcall): (1) `shopSetBoost {R, 0}`, `newcomerSet {R, seconds = 0}` → `newcomerState` on within 6 s. Sell one tree via the `visit` helper as Shop.lua's Cash Rush check: `sale.bonus` (or the cash delta minus the price) = 1 × price (x2 total). (2) `shopSetBoost {R, 1800}`, one more sale: bonus = 3 × price (x4). (3) `shopSetBoost {R, 0}`, `newcomerSet {R, seconds = 590}` → within 12 s `newcomerState` reads off with counted 600; a sale pays bonus 0. (4) Cleanup: `newcomerSet {R}` (nil), `shopSetBoost {R, 0}`. Nothing visible must change on screen (by eye: no chip, no toast).

**Out of scope (B).** Any UI, a profile field for existing players, offline time, non-sale income (daily, advent, quests are not multiplied).


## Amendment 3 (2026-12-07, planner-high): toast text within 5 words
`Localization_Test` "kid-simple limits" counts the en dash as a word (`words()` counts any token with a byte 128-255), so the step-8 text has 6. The test stays unchanged; the text changes, keeping the base chat's "welcome":

| Key | en | de |
|---|---|---|
| starterBoostToast | "Welcome! x2 Cash for 30 min" | "Willkommen! 30 Min. x2 Geld" |

Words: en 5, de 4. No dash. Everything else (key, `TOAST_KEYS` entry) stays; the by-eye check in part 4b reads this text.

## Amendment 4 (2026-12-07, planner-high): step 119b FAIL is a test-hook gap
Studio at `wip/CM2-BATCH7` c32f2a11: 119b "(1) newcomer x2 not on within 6 s"; by hand `newcomerSet {R, 0}` ok, `newcomerState` `{on=false}` without `counted`.

**Cause (code reading).** `newcomerState` drops `counted` only when `_seconds[R]` is `false`, i.e. `newcomerOf` returned `(true, nil)`. `setNewcomerForTest` has just written the field into the store and the cache (`_updateProfile` replaces `_profiles[userId]`), so the nil can only come from `SaveSlotService.newcomerOf`'s `legacyState == "Done"` branch: the Studio test account R is a migrated legacy player. Live behaviour is correct (an existing player gets no newcomer x2, Amendment 2 "Who is new"; R's real starter-boost grant on first activation is also correct). Not a game bug; the Studio hook cannot arm a legacy profile.

**Fix (test instrument only, no game rule change).**
1. `SaveSlotService`: runtime table `_newcomerTestOverride: {[number]: true}` (new in `new`). `setNewcomerForTest(userId, seconds)` sets `_newcomerTestOverride[userId] = if seconds ~= nil then true else nil` (after the write, also when the write fails). `newcomerOf`: the `legacyState == "Done"` branch returns `(true, nil)` only when `_newcomerTestOverride[userId] == nil`. `leave(userId, true)` and `closeProfile` clear the entry with the profile cache. The stored `legacyState` is never touched (Advent and welcome gift read it).
2. `newcomerState` adds `legacy = <cached profile legacyState or nil>` (via a new read-only `SaveSlotService:legacyStateOf(userId): string?`) so the playtester sees the reason. 119b part (1) records `legacy` in its NOTE line.
3. Headless (+1, `NewcomerBoostService_Test`): "test override arms a legacy profile": profile with `legacyState = "Done"` and field 0 → `refresh` off; `setNewcomerForTest(USER, 0)` + `resetForTest` + `refresh` → on; `setNewcomerForTest(USER, nil)` + `resetForTest` + `refresh` → off. Count: + 21 for the task.
4. Studio: rerun smoke + `only = {"119", "119b"}`; 119b parts 1-4 as written. Cleanup `newcomerSet {R}` (nil) also clears the override.

**Owner look-check (Rewards & Quests panel hiding the chip after a rejoin):** yes, acceptable existing behaviour (BOOSTHUD hides with the HUD while a panel holds the screen; the chip returns when it closes and the timer keeps running server-side). No change.
