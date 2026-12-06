# CM2-VIPDISMISS — VIP guest leaves after 60 s, "Send away" prompt

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`. Branch `wip/CM2-VIPDISMISS` from `main` (885a36c7); RC10 (place v598) stays the rollback base.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The unpaid VIP guest waits 60 s instead of 90 s, and the lot team can tap a second prompt "Send away" on him so he walks to his car and drives off at once. A paid VIP is never lost.

## Source of truth
- Owner finding (live RC10, PC, relayed by the base chat 2026-12-06): the VIP cannot be sent away and did not seem to leave; owner wants him gone "after about a minute". Base-chat ruling: allowed under the feature freeze (owner request, first update), `WaitSeconds` 90 → 60, "Send away" server-authoritative, session state only, no save, schema or grant change.
- `docs/plans/CM2-VIP.md` (VIP flow), `docs/plans/CM2-VIPID.md`, `docs/plans/CM2-RECEIPTCAP.md` (late receipts); TECHNICAL_ARCHITECTURE §3 (action protocol); CM2-G15 `Lot.Like` (the pattern copied here).

### Cause finding (90 s leave)
The leave works; no fix needed. Path: `ENTRY.Browsing` sends an `Offer` VIP into `VipWaiting` (`CustomerNpcService.lua` ~703); `Fsm.VipWaiting = { timeout = VipGuest.WaitSeconds, onTimeout = "WalkingOut" }`; `STEP.VipWaiting` calls `_walkOut` on `timedOut`; `_enter` hides `VipPrompt`/`VipBadge` on leaving the state; `WalkingOut` → `Departing` → `Done`. `VipWaiting` is not cut short by `MaxVisitSeconds` (450). Evidence: headless `CustomerNpcService_Test` "an unpaid VIP waits 90 s, then walks out" PASS (1830/1830 on 885a36c7); Studio step 102 (d) ("walks out after 92 s") PASS in the RC10 runs (PROGRESS archive 2026-12-05). Why it looked stuck: the 90 s count only from when he stands at the entrance (after the drive and walk-in), then he walks to his car and drives off, so he is visible about 2 min; a new offer comes 600 s after the last spawn. The real-click step below times the new 60 s live-like.

### Paid-VIP representation and guard
A paid VIP is `purchases.vipGuests` (pending count, `Purchases.vipPending`, via `companies:vipStatus(companyId).pending`), granted by the `VipGuest` receipt; `VipGuestService._servePending` turns the waiting `Offer` visit into `Paid` (`npc:payVip`) or spawns a `Paid` visit; the sale consumes the pending count. Guard: "Send away" acts only on an `Offer` visit in `VipWaiting` while `pending == 0` (else `VipPaid`); a `Paid` visit never shows the prompt and `dismissVip` refuses it. Race (receipt grants after the dismiss): `_servePending` finds the walking-out `Offer`, `payVip` fails, `active` clears, a `Paid` VIP spawns (existing late-receipt path, `PaidRetrySeconds`), so nothing is lost; a headless test proves it.

## Implementer tier
Tier: L. Reason: new remote action with validation and rate limit on the paid VIP flow (purchase-adjacent guard, receipt race).

## Skill checks
- roblox-collaboration-mode: owner-requested change under the freeze; no schema, grant or product change; record it in DECISION_LOG.
- roblox-networking: validate the envelope and payload (`Protocol.validateRequest`, exact keys, known plot ID), then ownership (the player's active save holds that plot) and state (Offer, VipWaiting, pending 0) on the server; own rate limit; the client sends no visit ID and no state.
- roblox-security: a ProximityPrompt is treated like a remote (the client prompt only sends the action; the server decides); no money moves; no client value trusted. No reach check (deliberate: own lot only, the action only removes a free offer).
- roblox-npc-ai: the send-away is a state transition (`VipWaiting` → `WalkingOut`) that owns the prompt cleanup (`_enter`), no direct avatar removal.
- roblox-input: prompt key F, gamepad ButtonY, distinct from the pay prompt (E / ButtonX); touch shows both stacked.
- roblox-localization: player text only through `Localization.lua` keys (en + de, the en text is the launch text); CM2-KID3 limits (toasts ≤ 5 words).
- roblox-luau-core: `--!strict`, no `a and b or c` with falsy `b`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `VipGuest.WaitSeconds = 60`, `VipGuest.DismissLimit` |
| `src/shared/Protocol.lua` | Change | action `Vip.Dismiss`, `actionSet`, payload validation |
| `src/server/Services/CustomerNpcService.lua` | Change | `dismissVip(visitId)` |
| `src/server/Services/VipGuestService.lua` | Change | `dismiss(companyId)` |
| `src/server/Services/CompanyStateService.lua` | Change | `_vipDismissLimiter`, `allowVipDismiss`, `forgetUser` |
| `src/server/Services/CustomerNpcWorld.lua` | Change | second prompt `VipDismissPrompt` in `showVipPrompt` |
| `src/server/main.server.lua` | Change | `dismissVip(player, request)` route in `handleBusinessAction` |
| `src/client/WorldLabels.client.lua` | Change | `PromptKind == "VipDismiss"` handler (Lot.Like pattern) |
| `src/shared/Localization.lua` | Change | 4 keys en + de |
| `tests/studio/Cases/{VipGuestService,CustomerNpcService,Protocol,CompanyStateService,Localization}_Test.lua` | Change | tests below |
| `tests/studio/Playtest/Steps/Shop.lua` | Change | step 102: (d) 62 s, new (e) |
| `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md`, `docs/PROGRESS.md` | Change | step 102 text, owner-request entry, evidence |

## Data and config
- `GameConfig.VipGuest.WaitSeconds = 60` (OWNER DECIDED 2026-12-06, was 90). Header comment: add "WaitSeconds 60 and Send away: owner 2026-12-06 (CM2-VIPDISMISS)".
- `GameConfig.VipGuest.DismissLimit = { limit = 3, window = 10 }` (PROVISIONAL, per player).
- No save field, no schema bump, no ShopConfig or receipt change.

## Steps
1. **Protocol.lua**: `Protocol.Actions.VipDismiss = "Vip.Dismiss" -- CM2-VIPDISMISS (main.server, not companies:handle)`; add to `actionSet`. Do not add it to the role/permission tables used by `companies:handle` (a request through `handle` stays `Forbidden`). In `validateRequest`, next to `LotLike`: payload has only `plotId` (`hasOnlyKeys`, else `UnexpectedField`), `plotId` in `GameConfig.PersonalPlotIds` (else `InvalidPlotId`).
2. **CustomerNpcService**: after `payVip`:
   `function CustomerNpcService:dismissVip(visitId: string): boolean` — `visit = self._visits[visitId]`; false unless `visit ~= nil and visit.vip == "Offer" and visit.state == "VipWaiting"`; then `visit.waitedSeconds += self._now() - visit.enteredAt`; `self:_enter(visit, "WalkingOut")` (not `_walkOut`: a sent-away guest is not counted as walked out; nothing was reserved, so no save write); return true. Comment `-- CM2-VIPDISMISS: the lot team sends the waiting (unpaid) VIP away; false when he is not waiting.`
3. **VipGuestService**: `function VipGuestService:dismiss(companyId: string): (boolean, string?)`:
   - `not GameConfig.VipGuest.Enabled` → `false, "VipGone"`.
   - `status = self._companies:vipStatus(companyId)`; nil → `false, "CompanyUnavailable"`.
   - `status.pending > 0` → `false, "VipPaid"` (checked before the visit, so a granted receipt always wins).
   - `active = runtime.active` (`self._runtime[companyId]`, no create); `active == nil or active.kind ~= "Offer"` → `false, "VipGone"`.
   - `self._npc:dismissVip(active.visitId)` false → `false, "VipGone"`; true → `true, nil`. Leave `runtime.active` (step 1 `_clearDone` clears it when the visit is gone) and `nextOfferAt` unchanged.
   Header comment: one line on dismiss; add `dismissVip` to the `deps` npc list.
4. **CompanyStateService**: in `new`: `self._vipDismissLimiter = Protocol.newRateLimiter(GameConfig.VipGuest.DismissLimit.limit, GameConfig.VipGuest.DismissLimit.window) -- CM2-VIPDISMISS`; `forgetUser` forgets it; `function CompanyStateService:allowVipDismiss(userId: number): boolean` exactly as `allowLike` (global `"*"`, `_limiter` with the action, then the own limiter).
5. **main.server.lua**: `local function dismissVip(player: Player, request)` next to `likeLot`:
   - `Protocol.validateRequest(request)` fail → `{ ok = false, errorCode = validationError }`.
   - `not companies:allowVipDismiss(player.UserId)` → `RateLimited`.
   - `companyId = saveSlots:activeCompanyId(player.UserId)`; `companyId == nil or plots:getPlot(companyId) ~= request.payload.plotId` → `Forbidden`.
   - `ok, code = vip:dismiss(companyId)`; fail → `{ ok = false, errorCode = code }`; success → `{ ok = true, data = { left = true } }` (no `revision`: session state only, no save change, like `likeLot`'s refusals).
   In `handleBusinessAction` (line ~1987; `vip` is in scope, created at ~353), after the `LotLike` branch: `if type(request) == "table" and request.action == Protocol.Actions.VipDismiss then return dismissVip(player, request) end`.
6. **CustomerNpcWorld.showVipPrompt**: constants `VIP_DISMISS_PROMPT = "VipDismissPrompt"`. The removal part also destroys `root:FindFirstChild(VIP_DISMISS_PROMPT)`. When on, after the pay prompt: `ProximityPrompt` `Name = VIP_DISMISS_PROMPT`, `ActionText = Localization.get("en", "vipSendAwayAction")`, `ObjectText = Localization.get("en", "vipSendAwayObject")`, `KeyboardKeyCode = Enum.KeyCode.F`, `GamepadKeyCode = Enum.KeyCode.ButtonY`, `HoldDuration = 0`, `MaxActivationDistance = GameConfig.VipGuest.PromptDistance`, `RequiresLineOfSight = false`, attributes `PromptKind = "VipDismiss"`, `PlotId = plotId`; parent `root`. No server `Triggered` connection.
7. **WorldLabels.client.lua**, after the Like handler: `local VIP_DISMISS_ERROR_KEYS = { VipPaid = "vipPaidStays", RateLimited = "saveErrorRateLimited", VipGone = "vipGone" }`; `local vipDismissInFlight = false`; a `PromptTriggered` handler for `player == Players.LocalPlayer and prompt:GetAttribute("PromptKind") == "VipDismiss"` with a string `PlotId`, not in flight: `UiKit.request(businessAction, "Vip.Dismiss", { plotId = plotId })`; ok → `showToast(UiKit.localized("vipSentAway"), false)`; error: `Forbidden` → no toast; any other code → `showToast(UiKit.localized(VIP_DISMISS_ERROR_KEYS[code] or "vipGone"), true)`.
8. **Localization.lua** (en / de, after `vipGone`):
   | Key | en | de |
   |---|---|---|
   | `vipSendAwayAction` | `Send away` | `Wegschicken` |
   | `vipSendAwayObject` | `VIP guest` | `VIP-Gast` |
   | `vipSentAway` | `The VIP guest leaves.` | `Der VIP-Gast geht.` |
   | `vipPaidStays` | `Paid VIP shops first.` | `Bezahlter VIP kauft zuerst.` |
   Add `vipSentAway` and `vipPaidStays` to `TOAST_KEYS` in the CM2-KID3 test.
9. **Shop.lua step 102**: `VIP_LEAVE_SECONDS = 62`; comment "(d) ... after 62 s". New (e) after (d), see Playtest. Module header: `(d) an unpaid VIP walks out after 62 s`, add the (e) text.
10. **Docs**: TEST_PLAN step 102 text: "92 s" → "62 s", append (e); DECISION_LOG entry "2026-12-06 CM2-VIPDISMISS: owner request via base chat, VIP WaitSeconds 60 and a Send away prompt (session only, no schema); the 90 s leave worked (cause: perceived)". PROGRESS entry with evidence.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| VipGuestService_Test | `send away leaves the waiting offer` | harness gets `dismissVip` (Offer + VipWaiting → state `WalkingOut`, true; else false); offer spawned at 20 s; `dismiss(A)` → true; visit `WalkingOut`; `promptable(A)` false; after the fake visit is removed, next offer still at spawn + 600 s |
| VipGuestService_Test | `send away refuses while a VIP is paid` | waiting Offer, `status.pending = 1` → `false, "VipPaid"`; visit still `VipWaiting`, `dismissVip` never called |
| VipGuestService_Test | `send away twice and without a VIP` | no active → `VipGone`; dismiss ok, second → `false, "VipGone"`; unknown company → `CompanyUnavailable` |
| VipGuestService_Test | `a receipt after send away still brings a paid VIP` | dismiss ok, then `pending = 1`, `wake(A)`: `payVip` false (visit leaving), a `Paid` spawn within `PaidRetrySeconds`; `stateForTest` active kind `Paid` |
| CustomerNpcService_Test | rename `an unpaid VIP waits 90 s, then walks out` → `an unpaid VIP waits WaitSeconds, then walks out` | unchanged body (reads the config, now 60) |
| CustomerNpcService_Test | `dismissVip sends the waiting VIP out` | `spawnVip(...,false)` to `VipWaiting`; `dismissVip` true; state `WalkingOut`; last `showVipPrompt` call for him has `on == false`; `countCalls(h, "npcCancel")` unchanged; second `dismissVip` false; a Paid VIP and a `visit:none` → false; the visit reaches `Done`, nothing sold |
| Protocol_Test | `Vip.Dismiss accepts only a known plot` | `{plotId="Plot_01"}` ok; `Plot_99` `InvalidPlotId`; extra key `UnexpectedField`; payload `{}` `InvalidPlotId` |
| CompanyStateService_Test | `Vip.Dismiss has its own rate limit` | `allowVipDismiss(88)` true `DismissLimit.limit` times, then false; after `window` + 1 s on the service clock true again |
| Localization_Test | existing tests | new keys in en and de; KID3 toast limits |

Idempotence: covered by "twice" (state-based, second call `VipGone`, no side effect). Expected count: 1830 + 7 new = **1837/1837** (the rename is not a new test).

## Playtest (Studio, via playtester)
Studio run now (cm2-task step 3: purchases-adjacent flow and remote). Smoke run plus:
1. Runner step `102 VIP_GUEST` (full-mode step, run singly with its `needs`): (a)-(c) unchanged; (d) the unpaid VIP is gone or `WalkingOut`/`Departing` 62 s after `VipWaiting`; then poll up to 40 s until (d)'s visit is gone. **(e)** `placeTree()` if R has no displayed tree; `vipSpawn {paid = false}`; `VipWaiting` within 30 s; his root has `VipPrompt` and `VipDismissPrompt`; `rawAction {remote = "Business"}` with `Vip.Dismiss {plotId = <a PersonalPlotIds entry ~= R.plotId>}` → `Forbidden`, he is still `VipWaiting`; `Vip.Dismiss {plotId = R.plotId}` → `ok`; within 3 s state `WalkingOut`/`Departing`/gone and neither prompt exists; the same request again (new requestId) → `VipGone`; cash unchanged, `vipState().pending == 0`, nothing sold. Request envelope as `Steps/Exploit.lua` `env` (`requestId = "pt102_" .. guid`). Detail gets ` dismiss=ok`.
2. Step 74 `EXPLOIT_FORGED` still PASS (`Vip.Dismiss` with `{hack = true}` → `UnexpectedField`).
3. Real click, desktop: `vipOffers off`, hook `vipSpawn {paid = false}` on R's lot; walk up: two prompts, "Let him shop" (E) and "Send away" (F), plus the badge. Do **not** press E (no purchase). Press F → toast "The VIP guest leaves.", prompts and badge gone at once, he walks to the sports car, it drives off. Second VIP, no input: stopwatch from when he stops at the entrance; prompts gone at 60 s ± 3; he leaves.
4. Real click, phone 666x374 (Device emulator): third VIP; both prompts readable, not overlapping each other or HUD buttons; tap "Send away" → same result as step 3. Screenshot of the two prompts.
5. End: `vipReset`, `vipOffers auto` restored as in step 102.

## Acceptance
- Checks: `lune run tools/check.luau` PASS (stylua --check, selene, headless tests **1837/1837**, rojo build).
- Unpaid VIP leaves 60 s after reaching the entrance (headless + step 102 (d) + stopwatch).
- "Send away" (F / ButtonY / tap) makes the waiting unpaid VIP walk out at once; prompts and badge disappear; no money, save, schema, receipt or grant change.
- Refused with `VipPaid` while a VIP is pending; a receipt granted after a send-away still brings a paid VIP; second request `VipGone`; another lot `Forbidden`; >3 requests per 10 s `RateLimited`; forged payloads refused.
- New player text only via the 4 keys, en + de, within CM2-KID3 limits.
- Studio step 102 PASS, smoke PASS, real-click desktop and 666x374 PASS (or BLOCKED stated precisely).

## Out of scope
- No reach check on `Vip.Dismiss`; no change to offer timing (`FirstDelaySeconds`, `IntervalSeconds`), price, multiplier, VIP looks or the pay prompt.
- No "never show VIPs again" setting; no schema bump (none allowed before Thu 2026-12-10 09:00).
- No backlog or BACKLOG_INDEX edits (filed by the other planner).
