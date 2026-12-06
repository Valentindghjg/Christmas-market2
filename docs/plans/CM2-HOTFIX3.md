# CM2-HOTFIX3 — Community pop-up fixes and same-session group check for daily rewards

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A non-member never gets the community Cash Rush or the 2x daily bonus; a player who joins the group during the session gets both without a rejoin; the "Would you like to join" pop-up no longer runs text under its close button on phones, never shows over a mode bar, and shows the right error text.

## Source of truth
Owner 2026-12-06 (base chat, verbatim): "dieses Would you like to join the group. Da dieses Pop-up ist ein bisschen verbuggt und wichtig ist, das soll auch geprüft werden. Also wenn man nicht in der Gruppe ist, dass man dann halt auch das nicht bekommt." Plans `docs/plans/CM2-COMMBOOST.md` (gate, claim order, Acceptance deviation "the error list also has BoostFull, GroupCheckFailed, ProfileUnavailable"), `docs/archive/plans/CM2-G11.md` (daily 2x for members). Feature freeze: bug fixes only, no schema bump, no new remote, no new action.

## Findings (evidence)
| # | Bug | Evidence |
|---|---|---|
| F1 | Daily 2x uses `player:IsInGroup`, which Roblox caches per server: a player who joins mid-session is still a non-member at every daily claim until a rejoin, while QuestPanel tells him "Thanks! Bonus starts next visit." The community claim already uses `GroupService:GetGroupsAsync`. | `src/server/main.server.lua:1433-1439` vs `:1477-1484`; `DailyRewardService.lua:54-69`; `QuestPanel.lua:523-528`; `Localization.lua:704` |
| F2 | On phones the pop-up body runs under the close button: the body spans the full content width from y=26 while the close box is x `cw-44..cw`, y `0..44` (18 px overlap). On compact screens `UiKit.cornerClose` keeps the layout box (no `onPhones`). The layout test never checks body vs close. | `UiTheme.lua:2621-2636`; `UiKit.lua:2035-2048`; `CommunityPopup.client.lua:72`; `UiTheme_Test.lua:2822-2842` |
| F3 | The pop-up gate ignores mode bars (stocking, layout, decor place, break area); the offer pop-up checks them. | `CommunityBoost.lua:248-255` vs `OfferPopup.client.lua:284-310` |
| F4 | `BoostFull`, `GroupCheckFailed`, `NoSave`, `ProfileUnavailable`, `Unavailable`, `InternalError` all show "Shop closed. Try later." in the community pop-up, contrary to the COMMBOOST plan's acceptance deviation. A player at the 6-h Cash Rush cap reads "Shop closed". | `CommunityPopup.client.lua:31-36, 228-232`; `Localization.lua:601-603` |
| F5 (by design, unchanged) | Closing, or any window claiming the modal slot while it shows, hides the pop-up for the rest of the session (`shown = true` in `show()`); it comes back next session until claimed. Join only opens the Roblox prompt; Claim is the only grant path and the server checks membership before the guard. | `CommunityPopup.client.lua:178-185, 206-234`; `CommunityBoostService.lua:79-93` |

Membership gating itself is correct server-side (non-member: `NotInGroup` before `markCommunityBoost`, `CommunityBoostService.lua:79-95`; daily `rewardFor(index, false)` pays 1x). F1 is the only reward bug. The owner's screenshot of "verbuggt" is still owed; anything it shows beyond F2-F4 becomes an amendment.

## Implementer tier
Tier: L. Reason: changes the membership check that gates money rewards (daily 2x cash, community Cash Rush) on the live server.

## Skill checks
- roblox-security: the client button is not an authority boundary; membership is checked only on the server, at claim time, before the once-guard is written.
- roblox-security: a failed group call never grants (community: `GroupCheckFailed`; daily: falls back to the last known membership of this server, default false).
- roblox-networking: no new remote or action; responses stay `{ok, errorCode, revision, data}`.
- roblox-gui: check every element pair that can show together (body vs close on PC and 666x374); reflow, do not shrink text.
- roblox-gui: UI shows server state; the pop-up's error text maps each server code.
- roblox-localization: player text only through keys in `src/shared/Localization.lua`, English and German tables both.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/server/main.server.lua` | Change | F1: daily `isInGroup` via GetGroupsAsync |
| `src/shared/UiTheme.lua` | Change | F2: body clear of close |
| `src/shared/CommunityBoost.lua` | Change | F3: `modeBar` in `PopupState` |
| `src/client/CommunityPopup.client.lua` | Change | F3 gate input, F4 error map |
| `src/shared/Localization.lua` | Change | F4 keys, F1 text |
| `tests/studio/Cases/DailyRewardService_Test.lua` | Change | gating tests |
| `tests/studio/Cases/CommunityBoostService_Test.lua` | Change | gating tests |
| `tests/studio/Cases/CommunityBoost_Test.lua` | Change | gate `Mode` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | body vs close, 666x374 |

No other file. `DailyRewardService.lua` and `CommunityBoostService.lua` stay unchanged (the daily service already re-checks membership on every claim and on join through its `isInGroup` dep; only the engine call behind the dep was stale).

## Data and config
No config change, no schema change. `GameConfig.DailyRewards.GroupId` stays 140777119.

## Steps
1. **F1, `main.server.lua`.** Add near the other shared requires: `local CommunityBoost = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CommunityBoost"))`. Before `local dailyRewards = DailyRewardService.new(`, add
   ```lua
   -- CM2-HOTFIX3: group membership through GetGroupsAsync, which sees a join made in this session
   -- (Player:IsInGroup is cached per server). Used by daily rewards; may yield or error.
   local function groupMember(userId: number, groupId: number): boolean
   	return CommunityBoost.inGroups(GroupService:GetGroupsAsync(userId), groupId)
   end
   ```
   In the daily deps, `isInGroup` keeps its `Players:GetPlayerByUserId` nil check (returns false) and then `return groupMember(userId, groupId)` instead of `player:IsInGroup(groupId)`. Remove no other line; the community `groupsOf` stays as is. Update the comment above `communityBoost` to "GetGroupsAsync (as the daily check)". No `pcall` here: `DailyRewardService:_isMember` already wraps the dep.
2. **F2, `UiTheme.communityPopupLayout`.** Body width ends 52 px before the content's right edge (like the title): without picture `body = box(0, 26, cw - 52, ch - 74)`; with picture `body = box(ph + 8, 26, cw - ph - 8 - 52, ch - 74)`. Nothing else in the layout moves.
3. **F3, `CommunityBoost.lua`.** `PopupState` gets `modeBar: boolean?`; `popupGate` passes `modeBar = s.modeBar == true` to `OfferRotation.gate`. Update the header comment line accordingly.
4. **F3, `CommunityPopup.client.lua`.** Add a local `modeBarShown(): boolean` identical to `OfferPopup.client.lua:284-299` (comment: "same rule as OfferPopup"), and `modeBar = modeBarShown()` in `currentGate()`. The resulting state string is `"Mode"`.
5. **F4, `CommunityPopup.client.lua`.** `ERROR_KEYS` becomes: `NotInGroup = "communityErrorNotInGroup"`, `AlreadyClaimed = "communityErrorAlreadyClaimed"`, `BoostFull = "shopErrorBoostFull"`, `GroupCheckFailed = "communityErrorCheckFailed"`, `RateLimited = "shopErrorBusy"`, `ClaimBusy = "shopErrorBusy"`. The fallback for any other code becomes `"communityErrorUnavailable"` (was `"shopErrorUnavailable"`).
6. **Localization** (English table next to `communityErrorAlreadyClaimed`, German table at the same place):
   | Key | English | German |
   |---|---|---|
   | `communityErrorCheckFailed` (new) | `Couldn't check the group. Try again soon.` | `Gruppe nicht prüfbar. Gleich nochmal versuchen.` |
   | `communityErrorUnavailable` (new) | `Not available right now. Try later.` | `Gerade nicht verfügbar. Später versuchen.` |
   | `dailyGroupJoined` (changed) | `Thanks! Your next daily reward is doubled.` | `Danke! Deine nächste Tagesbelohnung ist doppelt.` |
7. No change to the pop-up's once-per-session rule, timer, display order, Join behaviour or the QuestPanel join flow.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| DailyRewardService_Test | `join in session doubles the next claim (CM2-HOTFIX3)` | `withGroup(123)`: `isInGroup` false; `onPlayerJoined(USER)` → `DailyGroup` "Join"; claim → day 1, cash 400, `doubled` false; set `isInGroup` true; `now += DAY`; claim → day 2, cash 1000, `doubled` true, `DailyGroup` "Active"; `groupCalls == 3` (join + 2 claims, i.e. every claim asks) |
| DailyRewardService_Test | `override non-member gets no bonus (CM2-HOTFIX3)` | `isInGroup` returns true (must not be used); `setGroupForTest(123, false)` → claim day 1 cash 400 `doubled` false, `DailyGroup` "Join"; `now += DAY`; `setGroupForTest(123, true)` → day 2 cash 1000 `doubled` true; `groupCalls == 0` |
| CommunityBoostService_Test | `override gates membership (CM2-HOTFIX3)` | `groupsOf` errors (must not be used); `boost:setGroupForTest(GROUP, false)` → `NotInGroup`, `guard` nil, `storedGuard` nil, `rush` 0; `setGroupForTest(GROUP, true)` → ok, `rush` 1800, guard set; again → `AlreadyClaimed`, `rush` 1800 |
| CommunityBoostService_Test | `join in session (CM2-HOTFIX3)` | `groupsOf` returns `{}` → `NotInGroup`, guard nil, rush 0; advance the clock past the 60-s limit window; `groupsOf` returns `{{Id = GROUP}}` on the same service → ok, rush 1800 |
| CommunityBoost_Test | `popupGate mode bar (CM2-HOTFIX3)` | `state({modeBar = true})` → "Mode"; `state({computerOpen = true, modeBar = true})` → "Computer"; `state({modeBar = false})` → "Show" |
| UiTheme_Test | `community popup fits` (change) | size list adds `{666, 374}`; adds `expect.falsy(UiTheme.overlaps(placed.body, placed.close))` |
| UiTheme_Test | `community popup with picture (CM2-EVENTART)` (change) | size list adds `{666, 374}`; adds body vs close falsy; `body.w >= 200` still holds |

Use each file's existing helpers (`setup`, `claim`, `cash`, `rush`, `guard`, `storedGuard`, `withGroup`, `state`); follow the existing env pattern for swapping `isInGroup`/`groupsOf`. Expected count: 1856 + 5 new = 1861/1861 (if `main` moved, the previous count + 5).

## Playtest (Studio, via playtester)
Run NOW (rewards), smoke run plus these steps, on the test save with the tutorial done. Hidden steps use StudioTestService commands and `Company.GetSummary`.
1. Runner step **67 DAILY_REWARD** (existing; proves `dailyGroup {member=true}` pays day 4 +1400 doubled, `{member=false}` day 5 +900 not doubled, `Hidden` with group 0). → PASS.
2. H1 non-member: `communityGroup {groupId=140777119, member=false}`, `communityClear {userId}`; read Cash Rush seconds; `Community.Claim` → `ok=false`, `errorCode="NotInGroup"`; Cash Rush unchanged; `CommunityBoostClaimed` false; profile `communityBoostAt` nil (read via `communityBoostOf` or the attribute after `flush` + rejoin).
3. H2 member: `communityGroup {groupId=140777119, member=true}`; `Community.Claim` → ok, `data.boostSeconds` 1800, Cash Rush +1800 (or up to the cap), `CommunityBoostClaimed` true; a second claim (new request ID) → `AlreadyClaimed`, Cash Rush unchanged; replay of the first request ID → `DuplicateRequest` or `AlreadyClaimed`, Cash Rush unchanged.
4. H3 error text: `communityClear`, `member=false`, gui attribute `StudioCommunityPopupSeconds = 20` on `CommunityUI`; wait for `CommunityState` "Show"; click Claim → Body text equals `communityErrorNotInGroup`. Read the Body and Close `AbsolutePosition`/`AbsoluteSize` at 1564x730: no overlap.
5. H4 gate: with a mode bar open (enter stocking mode) past the threshold → `CommunityState` "Mode" or "Modal", popup not visible; with the tutorial reset to an active step → "Tutorial".
6. Clean up: `communityGroup {}`, `dailyGroup {}`, `communityClear {userId}`; `CommunityGroupId` = 140777119.
7. Look checks on PC 1564x730 and emulator profile "CM2 Phone 666x374": body text clear of the close button, buttons not overlapping, popup never over the Shop, Quest panel, computer or tutorial bar. If these cannot run hidden, mark them **owner look-check** in "Studio-Test ausstehend" (PC and phone) and say so in PROGRESS.
8. Owner live check after publish (not Studio-testable: real group join): an account outside NugatIndustries sees the pop-up, Claim → "Join the group first, then claim."; Join → join → Claim in the same session → "x2 cash for 30 minutes!"; next day the daily reward pays 2x without a rejoin.

## Acceptance
- Checks: `lune run tools/check.luau` green (stylua, selene, headless 1861/1861 or previous + 5, rojo build).
- F1-F4 fixed as in Steps; F5 unchanged. Playtest 1-6 PASS, 7 PASS or filed as owner look-check, 8 filed in "Studio-Test ausstehend" for the live check.
- No F9 errors from CommunityPopup, CommunityBoostService or DailyRewardService.
- Delivery: one hotfix commit straight to `main` (`fix: community pop-up and same-session group check (CM2-HOTFIX3)`), pushed; the reviewer records PROGRESS and the backlog entry. Must not touch `docs/plans/CM2-HOTFIX2.md` or HQ-door files; if both hotfixes land the same evening, rebase onto `main`, never force-push.

## Out of scope
Pop-up art, size, timer, display order or once-per-session rule; a live re-check of `DailyGroup` between claims (it updates on join and on each claim); a new remote to re-check membership after Join; QuestPanel layout; anything the owner's pending screenshot shows beyond F2-F4 (amendment).
