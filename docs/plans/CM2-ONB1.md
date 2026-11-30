# CM2-ONB1 — Onboarding funnel analytics

## Goal
From RC8 (before the ad, 2026-12-04) the Creator Hub funnels show where new players drop off: onboarding (milestones and each tutorial step) plus two first-session funnels.

## Source of truth
Backlog CM2-ONB1 (item 0e); DECISION_LOG 2026-11-29 onboarding overhaul, idea 13. Roblox `funnel-events.md` (2026-11-29): one-time funnels count a step's first instance per user; skipped steps back-fill; no `funnelSessionId`; rate 120 + 20 × CCU/min.

## Implementer tier
Tier: M. Reason: new server module wired across several services; no save, money, inventory or remote change.

## Skill checks
- analytics: built-in `AnalyticsService`, server only, every call in `pcall`; a failure never breaks gameplay.
- analytics: guard once per player per session (rate budget); steps ascending, a lower step after a higher one is dropped.
- analytics: no PII; step names are fixed English strings (not player text, no Localization keys).
- luau: `--!strict`; handlers called from `_withSession` must not yield.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/server/Services/OnboardingFunnel.lua` | New | config table, once guard, all AnalyticsService calls |
| `src/server/Services/CompanyMilestones.lua` | New | mixin: "Sold"/"Ordered" from a state diff |
| `src/server/Services/CompanyStateService.lua` | Change | install mixin; 2 lines in `_withSession` |
| `src/server/main.server.lua` | Change | wiring (step 4) |
| `src/server/Services/StudioTestService.lua` | Change | `funnelReset`, `funnelLog` |
| `tests/headless/run.luau` | Change | add both modules to the services map |
| `tests/studio/Cases/OnboardingFunnel_Test.lua`, `CompanyMilestones_Test.lua` | New | headless tests |
| `tests/studio/Playtest/Steps/Funnel.lua` | New | step `80 FUNNEL_FLOW`; `"Funnel"` after `"Tutorial"` in `RunPlaytest.lua` |
| `docs/TEST_PLAN.md`, `TECHNICAL_ARCHITECTURE.md` §11, `PROGRESS.md` | Change | full = 81 steps; one line on funnels; entry |

## Data and config (`OnboardingFunnel.Config`, PROVISIONAL)
- `Prefix` = Joined "Joined", SaveChosen "Save chosen", PlotChosen "Plot chosen", AtLot "At own lot" (`{key, name}` list).
- `FirstSaleAfter = "Checkout"`; `Suffix` = TutorialDone "Tutorial done".
- `Funnels.FirstSession` = Ordered "First order", Unlocked "First progression purchase".
- `PlayMinutes = {1, 3, 5, 10, 15, 30}` → funnel `"FirstSessionTime"`, step i `"Played <m> min"`.
- `buildSteps(tutorialSteps: {string}, firstSaleAfter: string): {{number: number, key: string, name: string}}`: Prefix; per tutorial step except `"Done"` key `"Tutorial:"..s`, name `"Tutorial: "..s`, with FirstSale "First sale" right after `Tutorial:<firstSaleAfter>`; Suffix; numbers 1..n. `error()` if `firstSaleAfter` is not a non-Done step. `OnboardingFunnel.Steps = buildSteps(Tutorial.Steps, Config.FirstSaleAfter)`.
- Today: 1 Joined, 2 Save chosen, 3 Plot chosen, 4 At own lot, 5 Tutorial: Order, 6 Tutorial: Stock, 7 Tutorial: Checkout, 8 First sale, 9 Tutorial done. A tutorial step logs when **reached** (`TutorialStep` value).
- Eligible: `profile.tutorialOffered ~= true` at join; others log nothing.

## Steps
1. `OnboardingFunnel.new(deps: { analytics: any, trace: boolean?, delay: ((number, () -> ()) -> ())? })` (`delay` default `task.delay`). Record per userId: `eligible, logged {[key]=true}, highest 0, atLot false, pendingTutorial?, stopped false, funnels {[name]=highest}, log {}`. All methods no-op for unknown, ineligible or stopped records (except `begin`, `forget`):
   - `begin(player, eligible)`: new record; if eligible `mark("Joined")` and `delay(m*60, fn)` per PlayMinutes; `fn` logs FirstSessionTime step i only if `_players[userId]` is still that record.
   - `mark(player, key)`: unknown, logged, or number ≤ highest → return. Else record it, `pcall(analytics.LogOnboardingFunnelStepEvent, analytics, player, number, name)`, append `{funnel="Onboarding", step, name, ok}` to `log` (cap 64, no retry). `"AtLot"` then sets `atLot` and replays `pendingTutorial` via `tutorial(player, it, false)`.
   - `tutorial(player, value: string?, changed: boolean)`: non-Done step → `pendingTutorial = value` if not atLot, else `mark("Tutorial:"..value)`. `"Done"` and changed → `mark("TutorialDone")`. `"Skipped"` and changed → `pcall(analytics.LogCustomEvent, analytics, player, "TutorialSkipped", 1)`, log `{funnel="Custom", step=1, name="TutorialSkipped", ok}`, `stopped = true`. Else nothing.
   - `milestone(player, key)`: `"Sold"` → `mark("FirstSale")`; `"Ordered"`/`"Unlocked"` → FirstSession step 1/2, same once + ascending rule per funnel, `pcall(analytics.LogFunnelStepEvent, analytics, player, funnelName, nil, step, name)`.
   - `forget(userId)`; `resetForTest(player)` = `begin(player, true)` without time steps; `logForTest(userId)` → clone of `log` (`{}` if unknown).
   - Each call: if `trace`, `print(string.format("[ChristmasMarket2] funnel %d %s %d %s", userId, funnel, step, name))`; the first failed pcall per server `warn`s `"[ChristmasMarket2] analytics call failed: "..tostring(err)`.
2. `CompanyMilestones.lua`: pure `mark(state) -> { sales: number, last: any? }` (`state.sales` if number else 0; `last` = last `state.history` entry if a table); pure `diff(before, state) -> {string}`: `"Sold"` first if sales grew; `"Ordered"` if walking `state.history` backwards until `rawequal(entry, before.last)` meets `kind == "OrderPlaced"`. `install(CompanyStateService)`: `setMilestoneHandler(handler: (companyId: string, milestone: string) -> ())`; `_syncMilestones(companyId, session, before)` only with a handler and `self._sessions[companyId] == session`, per name `pcall(handler, companyId, name)`, error → `warn(string.format("[ChristmasMarket2] milestone notify failed for %s: %s", companyId, tostring(err)))`.
3. `CompanyStateService.lua`: require + `CompanyMilestones.install(CompanyStateService)` after the CompanyTutorial install. `_withSession`: after the tutorial capture `local gotMark, markBefore = pcall(CompanyMilestones.mark, session.state)`; on success, **before** `_syncTutorial`: `if gotMark then self:_syncMilestones(companyId, session, markBefore) end` (First sale 8 before Tutorial done 9).
4. `main.server.lua`: require; `local funnel = OnboardingFunnel.new({ analytics = game:GetService("AnalyticsService"), trace = RunService:IsStudio() })`.
   - `onPlayerAdded`, after `SetAttribute("ProfileReady", true)`: `funnel:begin(player, profile.tutorialOffered ~= true)`.
   - `handleSaveAction`: `response.ok` and `action == Protocol.SaveActions.Plots` → `funnel:mark(player, "SaveChosen")` (other paths back-fill via Plot chosen).
   - Activation handler: after `SetAttribute("PlotId", plotId)` → `mark(player, "PlotChosen")`; after the `TutorialStep` line → `funnel:tutorial(player, companies:tutorialAttribute(companyId), false)`.
   - `spawnAtClaimedPlot`: after `PivotTo` → `mark(player, "AtLot")`. Tutorial handler loop: `funnel:tutorial(player, value, true)`.
   - New `companies:setMilestoneHandler` and the existing progression handler: per `saveSlots:playersOn(companyId)` player `funnel:milestone(player, milestone)` / `(player, "Unlocked")`.
   - `PlayerRemoving`: `funnel:forget(player.UserId)`; Studio hook deps `funnel = funnel`.
5. `StudioTestService`: `funnelReset({userId})` → `realPlayer` else `failure("NoPlayer")`, `context.funnel:resetForTest(player)`, `success(true)`; `funnelLog({userId})` → `success(context.funnel:logForTest(userId))`; bad arg → `failure("BadArgument")`.

## Hooks for later tasks
- ONB2: its lot spawn calls `funnel:mark(player, "AtLot")`; Plot chosen stays in activation.
- ONB3: rename `Tutorial.Steps` freely; set `FirstSaleAfter` to the step in which the first sale happens; keep `setTutorialChangedHandler`; update test 2; note the release date in PROGRESS (dashboard range).
- ONB4: append `GoalClaimed "First goal claimed"` to `Funnels.FirstSession` (append only). ONB6 may add a `WelcomeGift` custom event method.

## Tests (headless; 925 + 11 = 936)
| File | Test | Asserts |
|---|---|---|
| OnboardingFunnel_Test | step table | 9 steps 1..9, unique keys/names, [5] "Tutorial: Order", [8] FirstSale, [9] TutorialDone |
| | buildSteps new tutorial | Carry,Place,Sell,Manager,Order,Done + "Sell" → FirstSale 8, TutorialDone 11; bad after-step errors |
| | once, in order | SaveChosen ×2, PlotChosen, tutorial("Order") pending, AtLot → calls 1,2,3,4,5 |
| | ineligible | begin(false) + marks → 0 calls |
| | lower dropped | Sold (8) then SaveChosen → no call |
| | Done/Skipped | Done unchanged none; changed → 9; Skipped → one custom event, then nothing |
| | FirstSession | Ordered ×2, Unlocked → steps 1, 2 once, sessionId nil |
| | failure caught | erroring fake: no throw, no retry, log ok=false |
| | time steps | delays 60,180,300,600,900,1800; firing → FirstSessionTime 1..6; after forget none |
| CompanyMilestones_Test | sale and order | `BusinessState.new`, sales+1, record OrderPlaced → {"Sold","Ordered"} |
| | other changes | none → {}; "SellBack" → {} |

## Playtest (step 80, full mode, needs "03", `withNpcCleanup`)
1. `deleteLeftover(ctx.SAVE_T)`; `tutorialOffer {offered=false}`; `funnelReset`.
2. Create `SAVE_T`, `Save.Plots {saveId}`, `playSave` → `funnelLog` (poll ≤ 5 s) Onboarding 1..5; `orderTrees(R.userId,1)` → 6 and FirstSession 1.
3. `playSave(ctx.saveA)` → no new Onboarding entry; `tutorialSet Stock`, order, `advance(DELIVERY_WAIT)`, `awaitDelivery`, `placeOne` → 7; `npcVisit(8)`, poll CheckingOut, `serveCounter()` → 8, 9.
4. Log = Onboarding 1..9 in order with `Steps` names, FirstSession 1 once; Studio output shows the trace lines. `deleteLeftover(ctx.SAVE_T)`. Detail `"onboarding 1..9 in order, FirstSession 1"`.

## Acceptance
- `stylua --check src tests`, `selene src tests` 0/0, headless 936 passed, `rojo build` (default and release).
- Backlog (a)–(c); smoke + step 80 PASS.

## Out of scope
Dashboard setup, client or economy events, save fields, ONB2/ONB3 behaviour.
