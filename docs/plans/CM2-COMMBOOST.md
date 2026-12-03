# CM2-COMMBOOST — Community boost: join the group, x2 cash for 30 minutes, pop-up after 12 min

Written by: `planner-high`. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports.

## Goal
Once per player profile, a player who joined the owner's group claims 30 min of Cash Rush in the save being played. A pop-up offers it after 12 min of play. The group id is set now (PC-38 resolved), which also switches on the existing 2x daily-reward group bonus.

## Source of truth
DECISION_LOG 2026-12-03 "favorite prompt, invite button, Advent for new players, community boost", item 4 and the 12-min addendum (stacking line PROVISIONAL). Backlog CM2-COMMBOOST (a)-(g). PC-38: community "NugatIndustries", GroupId 140777119. Patterns: `WelcomeGiftService`, `DailyRewardService`, `OfferPopup.client.lua`.

## Implementer tier
Tier: L. Reason: money (Cash Rush grant), a profile guard field written by `UpdateAsync`, and a new rate-limited remote.

## Skill checks
1. networking: the payload is exactly `{}`. Seconds, limits and the group id come from server config. The client's `PromptJoinAsync` result is never trusted.
2. security: membership is checked on the server only.
3. data: the guard is written only inside `UpdateAsync` (`_updateProfile`), as a whole finite number.
4. server-data: the guard is written before the grant. A refused grant reverts exactly this write (`at` compare). A failed revert only warns: the boost is lost at most once, never paid twice.
5. networking: the limiter is per user and per action, with `forgetUser` on leave. A busy flag stops parallel claims.
6. gui: pure `UiTheme` layout. Touch targets ≥ 44, text ≥ 12 px. The popup never covers the tutorial or another modal.
7. localization: all text uses keys (English and de). No text promises a reward for a like.
8. luau: `--!strict`; engine calls injected; yielding calls in `pcall`.

## Files
| File | Change |
|---|---|
| `src/shared/GameConfig.lua` | GroupId; `CommunityBoost` block |
| `src/shared/CommunityBoost.lua` (new) | pure helpers |
| `src/shared/SaveProfile.lua` | guard validation |
| `src/shared/Protocol.lua` | `Community.Claim` |
| `src/shared/Localization.lua` | 7 keys, English and de |
| `src/shared/UiTheme.lua` | popup spec and layout |
| `src/server/Services/SaveSlotService.lua` | guard read, mark, revert, test setter |
| `src/server/Services/CompanyQuests.lua` | reward kind |
| `src/server/Services/CommunityBoostService.lua` (new) | claim service |
| `src/server/main.server.lua` | wiring and routing |
| `src/server/Services/StudioTestService.lua` | 2 commands |
| `src/client/CommunityPopup.client.lua` (new) | pop-up |
| `tests/studio/Cases/CommunityBoost_Test.lua`, `CommunityBoostService_Test.lua` (new) | tests |
| `tests/studio/Cases/SaveProfile_Test.lua`, `Protocol_Test.lua`, `UiTheme_Test.lua`, `DailyRewardService_Test.lua` | tests |
| `docs/TECHNICAL_ARCHITECTURE.md` | §3 action list entry after `Advent.Open` |

## Data and config
- `GameConfig.DailyRewards.GroupId = 140777119`, comment `-- NugatIndustries (PC-38, owner 2026-12-03); also CM2-COMMBOOST`. OWNER DECIDED.
- After `DailyRewards`: `GameConfig.CommunityBoost = { PopupAfterSeconds = 12 * 60, BoostSeconds = 1800, ClaimLimit = { limit = 3, window = 60 } }`. Popup and boost are OWNER DECIDED, the limit is PROVISIONAL. The group id is always read from `DailyRewards.GroupId`.
- Profile field `communityBoostAt`: nil = not claimed, otherwise whole os.time seconds. No version bump, as with `welcomeGiftAt`.
- The grant adds 1800 s to `purchases.boosts.CashX2` of the active save via `grantReward`, capped at `ShopConfig.BoostCapSeconds`. `Purchases.cashMultiplier` is unchanged, so with Golden Till the total is x4.
- Player attributes: `CommunityGroupId` (number, effective id, 0 = hidden) and `CommunityBoostClaimed` (boolean).

## Steps
1. **GroupId.** Set the value above (~line 118). This switches the daily 2x group bonus on live: `DailyGroup` becomes "Join" or "Active", and the QuestPanel join button shows. Any `DailyRewardService_Test` test that relied on the default 0 gets the existing `withGroup(0, ...)` wrapper. Do not change asserted values.
2. **`CommunityBoost.lua`** (requires GameConfig and OfferRotation):
   - `isGuard(value: unknown): boolean`: same as `WelcomeGift.isGuard`.
   - `inGroups(groups: unknown, groupId: number): boolean`: true only when groupId is a whole number > 0 and an `ipairs` entry of the table `groups` is a table with `Id == groupId`.
   - `popupGate(s): string`. Fields of `s`: `groupId: unknown`, `claimed`, `shown`, `playSeconds`, `threshold`, plus the `OfferRotation.gate` fields (`companyReady`, `hasPlot`, `tutorialStep`, `modal`, `baseLayer`, `computerOpen`). The first match wins:
     1. `"NoGroup"`: groupId is not a number > 0.
     2. `"Claimed"`
     3. `"Shown"`
     4. `"Waiting"`: playSeconds < threshold.
     5. Otherwise the `OfferRotation.gate` result.
3. **SaveProfile.validate**, after the `welcomeGiftAt` check: `if not CommunityBoost.isGuard(profile.communityBoostAt) then return false end`, comment `-- CM2-COMMBOOST: nil = not claimed (no version bump)`.
4. **SaveSlotService**, a new section after "Welcome gift" in the same style:
   - `communityBoostOf(userId): (boolean, number?)` reads the cached profile.
   - `markCommunityBoost(userId, now): (number?, string?)` runs in `_updateProfile`. A stored non-nil value gives `(nil, "AlreadyClaimed")`; otherwise it sets `now`.
   - `revertCommunityBoost(userId, at): boolean` clears the field only while it equals `at`.
   - `setCommunityBoostForTest(userId, at: number?): boolean`.
5. **CompanyQuests:** `REWARD_KINDS.CommunityBoost = true`.
6. **Protocol:** `Actions.CommunityClaim = "Community.Claim"` (comment `-- CM2-COMMBOOST: main.server.lua -> CommunityBoostService, never companies:handle`). Add it to `actionSet`, and give `validateRequest` a branch identical to `DailyClaim` (non-empty payload → `UnexpectedField`).
7. **`CommunityBoostService.lua`** (its header comment states the claim order):
   - `new(deps)`: `saveSlots`, `companies`, `clock` (os.time), `groupsOf(userId)` (may yield or error), `setAttribute`. Sets `_limiter` from `Config.ClaimLimit`, `_busy = {}`, `_override = nil`.
   - `_groupId()` returns the override's groupId when set, else `GameConfig.DailyRewards.GroupId`.
   - `_claim(userId)` checks in this order:
     1. groupId 0 → `Unavailable`.
     2. `communityBoostOf`: not open → `ProfileUnavailable`; claimed → `AlreadyClaimed`.
     3. No active company, or not `isAvailable` → `NoSave`.
     4. `companies:boostSeconds(companyId)` nil → `NoSave`. If it + BoostSeconds > `BoostCapSeconds` → `BoostFull`. This runs before the guard so the one-time claim is not wasted.
     5. Membership: the override's `member`, else `pcall(groupsOf, userId)`. A pcall error → `GroupCheckFailed`; `not inGroups` → `NotInGroup`.
     6. `markCommunityBoost(userId, clock())`: on failure return its code, or `ProfileUnavailable`.
     7. If the same company is still active: `grantReward(companyId, userId, "CommunityBoost", 0, 0, { boostSeconds = Config.BoostSeconds })`, else `NoSave`.
     8. A refused grant → `revertCommunityBoost`. If that fails, warn `"[ChristmasMarket2] community boost lost for %d: %s"`. Return the failure code.
     9. Success: `{ ok = true, revision = result.revision, data = { boostSeconds = result.boostSeconds } }`.
   - `handle(userId, request)`: as in `DailyRewardService:handle` (validate, `UnknownAction`, `RateLimited`, `ClaimBusy`, pcall → `InternalError`, then `refresh`).
   - `refresh(userId)`: with an open profile, sets both attributes.
   - Also `refreshAll(userIds)`, `onPlayerJoined` (= refresh), `forgetUser` (`Protocol.forgetUser`), and `setGroupForTest(groupId?, member?)` (both nil clears; as in DailyRewardService).
   - `GetGroupsAsync`, not the server-cached `IsInGroup`: it sees a join made in the same session.
8. **main.server.lua:**
   - Build `communityBoost` after `welcomeGift` with `clock = os.time`, `setAttribute = setPlayerAttribute` and `groupsOf = function(userId) return GroupService:GetGroupsAsync(userId) end`. Add the GroupService service if it is missing.
   - Join flow, beside `advent:onPlayerJoined`: `task.spawn(function() communityBoost:onPlayerJoined(player.UserId) end)`.
   - PlayerRemoving: `communityBoost:forgetUser(player.UserId)`.
   - In `handleBusinessAction`, after the AdventOpen branch, route `Protocol.Actions.CommunityClaim` to `communityBoost:handle(player.UserId, request)`.
   - Add `communityBoost` to the StudioTestService context.
   - TECHNICAL_ARCHITECTURE entry: `` `Community.Claim` (CM2-COMMBOOST: `{}`; routed like `Daily.Claim`; 3 per 60 s; `Unavailable`, `ProfileUnavailable`, `AlreadyClaimed`, `NoSave`, `BoostFull`, `GroupCheckFailed`, `NotInGroup`, `ClaimBusy`; once per profile via `communityBoostAt`; kind `CommunityBoost` = 1800 s Cash Rush) ``.
9. **StudioTestService:**
   - `communityGroup({groupId?, member?})`: validates like `dailyGroup`, calls `setGroupForTest`, then `refreshAll(saveSlots:activeUserIds())`.
   - `communityClear({userId})`: calls `setCommunityBoostForTest(userId, nil)` and `refresh(userId)`, then returns `success(written)`.
10. **UiTheme:**
    - Spec: `UiTheme.CommunityPopup = { width = 360, height = 150, compactWidth = 340, compactHeight = 120, pad = 10, buttonWidth = 150, compactButtonWidth = 140 }`.
    - Pure refactor: move the frame placement of `offerPopupLayout` (from `local o =` through the mini-card loop) into `local function popupFrame(m, w, h): Box?`. The offer tests must stay unchanged.
    - `export type CommunityPopupLayout = { frame, close, title, body, join, claim: Box }`.
    - `communityPopupLayout(m): CommunityPopupLayout?` is nil when the frame is nil. With `cw = w - 2*pad`, `ch = h - 2*pad` and `bw` the button width (compact or not):

      | Box | Value |
      |---|---|
      | close | `(cw-44, 0, 44, 44)` |
      | title | `(0, 0, cw-52, 24)` |
      | body | `(0, 26, cw, ch-74)` |
      | join | `(0, ch-44, bw, 44)` |
      | claim | `(cw-bw, ch-44, bw, 44)` |
11. **Localization**, after `welcomeGiftToast`:

    | Key | English | de |
    |---|---|---|
    | communityTitle | "Join our community!" | "Tritt unserer Community bei!" |
    | communityBody | "Enjoying the game? Give it a like! Join our Roblox group to get x2 cash for 30 minutes." | "Gefällt dir das Spiel? Gib ihm ein Like! Tritt unserer Roblox-Gruppe bei und erhalte 30 Minuten x2 Geld." |
    | communityJoin | "Join group" | "Gruppe beitreten" |
    | communityClaim | "Claim x2 cash" | "x2 Geld abholen" |
    | communityClaimed | "x2 cash for 30 minutes!" | "x2 Geld für 30 Minuten!" |
    | communityErrorNotInGroup | "Join the group first, then claim." | "Tritt zuerst der Gruppe bei, dann abholen." |
    | communityErrorAlreadyClaimed | "You already got this boost." | "Diesen Boost hast du schon bekommen." |
12. **`CommunityPopup.client.lua`**, built like OfferPopup:
    - Gui: `UiKit.screenGui("CommunityUI", 14)`. Frame `CommunityPopup` with `UiKit.window` and padding 10.
    - Children: `Title` (size 18); `Body` (`TextSize.Small`, wrapped, top-aligned); `Join` (PRIMARY); `Claim` (SAND); `Close` styled like the offer close.
    - `onLayout` → `communityPopupLayout`; a nil layout hides the popup.
    - Play timer: `playSeconds` adds the `os.clock` delta each 1 s while `CompanyReady == true` (menu time not counted), across save switches in the session. `threshold` = `PopupAfterSeconds`; in Studio the gui attribute `StudioCommunityPopupSeconds` (≥ 1) overrides it, read like OfferPopup's `configured`.
    - From the threshold on, it runs `popupGate` every 5 s (local `RETRY_SECONDS = 5`) with `groupId` = attribute `CommunityGroupId`, `claimed` = `CommunityBoostClaimed == true`, the session flag `shown` and OfferPopup's gate fields. The result goes into the gui attribute `CommunityState`.
    - On "Show": `shown = true`, `UiKit.claimModal("Community", hide)`, Body = `communityBody`, both buttons visible. An active tutorial or an opened computer closes the popup, as in OfferPopup.
    - Join: `pcall(GroupService.PromptJoinAsync, GroupService, CommunityGroupId)`; the result is ignored.
    - Claim (in-flight guard): `UiKit.request(BusinessAction remote, "Community.Claim", {})`.
      - ok: Body = `communityClaimed`, buttons hidden, `task.delay(3, hide)`.
      - Error: `NotInGroup` → `communityErrorNotInGroup`; `AlreadyClaimed` → `communityErrorAlreadyClaimed`; `RateLimited` and `ClaimBusy` → `shopErrorBusy`; anything else → `shopErrorUnavailable`.
    - Close: `hide()` releases the modal. No reopen this session.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| CommunityBoost_Test | guard values | nil, 0, 1733200000 true; -1, 1.5, NaN, math.huge, "x" false |
| CommunityBoost_Test | inGroups | `{ {Id=5} }`,5 true; `{ {Id=6} }`,5, nil,5, `{ {Id=0} }`,0, `{"x"}`,5 false |
| CommunityBoost_Test | popupGate order | NoGroup (0, nil), Claimed, Shown, Waiting (719 < 720), Tutorial, Modal, Show |
| CommunityBoostService_Test | grants once | ok, CashX2 0 → 1800, guard set, attribute true; second claim `AlreadyClaimed`, CashX2 still 1800 |
| CommunityBoostService_Test | across saves | claim on A, switch to B: `AlreadyClaimed`, B unchanged |
| CommunityBoostService_Test | second server | field in the fake store but not in the cache: `AlreadyClaimed` from mark, no grant |
| CommunityBoostService_Test | cap | cap-1000 → `BoostFull`, guard nil; cap-1800 → ok, CashX2 = cap |
| CommunityBoostService_Test | refusals | GroupId 0 `Unavailable`; groupsOf `{}` `NotInGroup`; groupsOf errors `GroupCheckFailed`; no company `NoSave`; all leave guard nil and CashX2 unchanged |
| CommunityBoostService_Test | revert | member removed from `state.members`: `Forbidden`, guard back to nil |
| CommunityBoostService_Test | limits | 4th claim in 60 s `RateLimited`; payload `{x=1}` `UnexpectedField` |
| SaveProfile_Test | communityBoostAt guard | valid with nil and 1733200000; invalid with -1 and 1.5 |
| Protocol_Test | Community.Claim payloads | `{}` ok, `{a=1}` `UnexpectedField` |
| UiTheme_Test | community popup fits | 1564x730 and 844x390: not nil, frame on screen, buttons ≥ 44 high and not overlapping, body.h ≥ 30, title.w ≥ 200 |
| DailyRewardService_Test | owner group id | `GroupId == 140777119`; with a member fake, `DailyGroup` "Active" and day 1 pays 800 |

## Playtest (Studio, via playtester)
Required now (money and save). Smoke run plus these steps, on a test save with the tutorial done:
1. Run `communityGroup {groupId=140777119, member=true}` and `communityClear {userId}`, and set the gui attribute `StudioCommunityPopupSeconds = 20`. → The popup shows after ~20 s of play, `CommunityState` reads "Show", and `TextFits` is true on Title and Body at 1564x730.
2. Press Claim. → The body reads "x2 cash for 30 minutes!", the summary Cash Rush is +1800 (read before and after), and `CommunityBoostClaimed` is true. A second claim → `AlreadyClaimed`.
3. Rejoin. → No popup; state "Claimed".
4. Run `communityClear`, rejoin, and keep the Shop open past 20 s. → State "Modal", no popup; it opens ≤ 5 s after the Shop closes. With the tutorial active: state "Tutorial".
5. `communityGroup {groupId=0}`, then rejoin. → State "NoGroup".
6. `communityGroup {}`. → `CommunityGroupId` = 140777119 and `DailyGroup` is "Join" or "Active", not "Hidden". The QuestPanel shows the join button or the 2x line. Phone 844x390 goes into the RC10 phone check (8).

## Acceptance
- `lune run tools/check.luau` PASS: the previous count plus the new tests, all passing. ui_scan 0.
- Backlog (a)-(g) as settled above. Deviation: the error list also has `BoostFull`, `GroupCheckFailed`, `ProfileUnavailable` and `ClaimBusy`.
- Playtest 1-6 PASS. No F9 errors from CommunityPopup or CommunityBoostService.

## Out of scope
- The daily bonus keeps the per-server cached `IsInGroup`: a join during the session doubles the daily reward only after a rejoin. A possible follow-up moves it to `GetGroupsAsync`.
- No detection of likes or favourites and no reward for them. `cashMultiplier` and Golden Till are unchanged.

## Amendment 1 (2026-12-03, planner-high)
Answers the implementer's stop report. Everything not named here stays as above.

1. **Compact pop-up height.** `UiTheme.CommunityPopup.compactHeight = 128` (was 120). At 844x390 that gives `ch` 108 and `body.h` 34; the body formula `ch-74` and the UiTheme_Test row (`body.h ≥ 30`) stay unchanged. Checked with `communityPopupLayout`: the frame still fits at 844x390 (room up to 220), 740x360 and 667x375. 34 px holds two lines of `TextSize.Small` (13 px); the new body text (item 2) is one line or two at width 320.
2. **`communityBody` shortened** to the default 8-word class. `Localization_Test` stays unchanged (no `ALLOW` entry, no new class):

   | Key | English | de |
   |---|---|---|
   | communityBody | "Like the game? Get x2 cash for 30 minutes!" | "Gefällt dir das Spiel? 30 Minuten x2 Geld!" |

   Counted words: en 8, de 7 ("30" has no letter). The title "Join our community!" and the "Join group" button carry the community part. No text promises a reward for a like (skill check 7): the reward comes from the group join.
3. **Playtest step 1** also checks `TextFits` on Body at 844x390.
4. **Accepted implementer changes:**
   - `tests/headless/run.luau` is added to Files: it registers `CommunityBoostService` (services) and `CommunityBoost` (shared sources). Without it the runner crashes.
   - `CommunityBoost.lua` does not require `GameConfig`. The helpers get `groupId` and `threshold` as arguments, so it requires only `OfferRotation`. This replaces "requires GameConfig and OfferRotation" in step 2.

## Amendment 2 (2026-12-03, planner-high): playtest step 67 FAIL
Full run at 1cc16de: 107/108, `FAIL 67 DAILY_REWARD | DailyGroup Active` (108/108 at ab097a4).

**Cause.** In part (1), step 67 calls `dailyGroup {}`. That clears the override, so `DailyRewardService:_groupInfo` falls back to `Config.GroupId`. Before COMMBOOST that value was 0, so the state was "Hidden". Now it is 140777119, and the Studio test user is a member of that group, so the state is "Active". The game is correct: owner decision PC-38 sets the group, and playtest step 6 above expects "Join" or "Active" after `dailyGroup {}`. The step's expectation is out of date.

**Implementer tier.** S: one test-only line, no game code and no money logic. The playtest change and the unit test below are test instruments only.

**Change** (tests only; no `src/` change):
| File | Change |
|---|---|
| `tests/studio/Playtest/Steps/Quests.lua` line 79 | `call("dailyGroup", {})` becomes `call("dailyGroup", { groupId = 0 })`. `setGroupForTest(0, nil)` then sets the override `{groupId = 0, member = false}`, and `DailyRewards.groupState(0, false)` returns "Hidden". Leave the clearing call at the end of the step (line 152, `dailyGroup {}`) as it is. |
| same file, header comment line 10 | "with the group override and the streak cleared" becomes "with the group override `{groupId = 0}` and the streak cleared". |
| `tests/studio/Cases/DailyRewardService_Test.lua` | Add a test after "owner group id": `t.test("test override group 0 hides the bonus", ...)`. Use `env = setup(true)` with `env.isInGroup` returning `groupId == 140777119`. Call `env.daily:setGroupForTest(0, nil)` and `env.daily:refresh(USER)`, then expect `DailyGroup == "Hidden"`. A `claim(env)` gives `data.cash == 400` and `doubled == false`. Then call `env.daily:setGroupForTest(nil, nil)` and `env.daily:refresh(USER)`, and expect `DailyGroup == "Active"`. |

**Headless.** `lune run tools/check.luau` PASS with the previous count + 1, and ui_scan 0.

**Studio re-run** (playtester). Run the smoke run, then `only = {"67"}` with the full-mode step. Expect PASS on 67: "Hidden" in part (1), "Active" with 1400 in part (5) and "Join" with 900 in part (6). No F9 errors from DailyRewardService. Record the result in PROGRESS. This clears the step 67 FAIL from the full run at 1cc16de; the other 107 steps are unaffected because only step 67 calls `dailyGroup`.
