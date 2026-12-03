# CM2-ONB4 — Next goal in the HUD and an early unlock

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester` (Haiku 5.5). Reviewed and committed by: `reviewer` (Sonnet 5.5, high). Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.
**Order:** runs only after CM2-NET1 has landed on `main` (it edits NET1's versions of the shared files, e.g. `isOnboarding` with `netHintDone`). Straight to `main`, no hold. Code freeze Sun 2026-12-06 ~12:00 CET: not green by then → `wip/CM2-ONB4`.

## Goal
The HUD goal card always shows one next goal from a fixed ladder ("Sell 3 trees", "Add a parking spot", …) with a progress bar; a met goal turns into "Collect $150!" and one tap pays it, once, on the server. A fresh save reaches and collects goal 1 within 3-5 minutes.

## Source of truth
Backlog CM2-ONB4 (`docs/BACKLOG_LATER.md`, ideas 6 and 7) (a)-(c); DECISION_LOG 2026-11-29 "first-session onboarding overhaul" B (6), (7); DECISION_LOG 2026-11-30 "kid-simple UI" rule (4) and ruling "ONB4's goal card is the HUD's one next goal (KID2 reserves its slot)"; DECISION_LOG "one release before the ad" (3) order NET1 → ONB4; GAME_DESIGN "Quests" (claims idempotent, no offline income).
Planner rulings (minor gameplay/technical):
- (R1) The ladder reads **lifetime save state** (sales, parking, staff, lot, HQ), not events; only the step is stored; no offline income.
- (R2) Rewards are cash only (PROVISIONAL values below). The "early unlock" is goal 2 (a 2nd parking space, $400, bought with goal 1's $150 plus sales). Species are not gated here (all 4 orderable from the start), so the backlog's "→ next species" example is dropped.
- (R3) Saves that existed before this update skip goals already met at load, without pay (no windfall for veterans); fresh saves start at step 0.
- (R4) Card precedence: ladder goal (collect or in progress) > today's quest line (QuestPanel, unchanged). After the last ladder goal the card shows the quest line as today.
- (R5) **No schema bump; optional field** `onboarding.goalStep`. Why: (1) a bump to 29 now would land before 27 (DECO3) and 28 (COCOA1) exist, so saves at 29 would never run their migrations; (2) old code (rollback) ignores unknown keys in `onboarding` (`isOnboarding` checks named keys only); (3) the field is filled by a load-time normalize like `Purchases.normalize`/`Reviews.normalize`, idempotent (only when nil).

## Implementer tier
Tier: L. Reason: new remote action that credits cash, plus a persisted save field filled at load.

## Skill checks
- security: client sends only `{ step }`; reward, target and progress come from `GameConfig.Goals` and server state inside the company critical section; no client cash change.
- networking: `Goal.Claim` validated in `Protocol.validate` (exact keys, integer range, NaN-safe via `isFiniteInteger`); shared company limiter; idempotent through envelope `requestId` (replay → `DuplicateRequest`) and the step check (new id → `GoalStale`).
- data: no bump (R5); validate rejects bad `goalStep`; old saves load; normalize never pays.
- gui: card stays in `layout.toast`; the bar sits inside the card (no new overlap); phone 844x390 and desktop 1920x1080 probe 0.
- gui/ui_scan: no literal `Color3`, font or `TextSize` in `src/client`; colours from `UiKit.Colors`, sizes from `UiTheme`.
- localization: all text through `hudGoal*` keys (en + de), ≤ 6 words (existing `hudGoal` hint check).
- game-design: one goal at a time, measurable chunks, juice on collect.
- luau: `--!strict`; `GoalLadder` pure, requires only `GameConfig`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GoalLadder.lua` | New | step 2 |
| `src/shared/GameConfig.lua` | Change | `GameConfig.Goals` |
| `src/shared/BusinessState.lua` | Change | step 3 |
| `src/shared/Protocol.lua` | Change | step 4 |
| `src/server/Services/CompanyQuests.lua` | Change | step 5 (`_claimGoal`, `goalView`) |
| `src/server/Services/CompanyStateService.lua` | Change | step 6 |
| `src/shared/UiTheme.lua` | Change | step 7 |
| `src/shared/Localization.lua` | Change | step 8 |
| `src/client/UiController.client.lua` | Change | step 9 |
| `tests/headless/run.luau` | Change | `GoalLadder = "src/shared/GoalLadder.lua"` in `sourcePaths` |
| `tests/studio/Cases/GoalLadder_Test.lua` | New | tests |
| `tests/studio/Cases/{BusinessState,SaveMigration,Protocol,CompanyStateService,CompanySummaryProtocol,UiTheme,GameConfig}_Test.lua` | Change | tests; update any exact `onboarding` table assertion to include `goalStep = 0` |
| `tests/studio/Playtest/Steps/Goals.lua` | New | step 90 |
| `tests/studio/Playtest/RunPlaytest.lua` | Change | install `"Goals"` right before `"Exploit"` |
| `docs/GAME_DESIGN.md`, `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md` | Change | one line each: ladder (Quests section), step 90, rulings R1-R5 |

## Data and config
`GameConfig.Goals` (after `GameConfig.Quests`), all PROVISIONAL:
```
GameConfig.Goals = {
	Ladder = {
		{ kind = "SellTrees", target = 3, rewardCash = 150 },
		{ kind = "ParkingTier", target = 2, rewardCash = 200 },
		{ kind = "SellTrees", target = 15, rewardCash = 300 },
		{ kind = "HireStaff", target = 1, rewardCash = 500 },
		{ kind = "LotExpansion", target = 1, rewardCash = 600 },
		{ kind = "SellTrees", target = 50, rewardCash = 800 },
		{ kind = "HqLevel", target = 2, rewardCash = 1000 },
		{ kind = "SellTrees", target = 150, rewardCash = 1500 },
	},
}
```
Kinds (`have` from state, `base` = start value): `SellTrees` = `state.sales` (base 0); `ParkingTier` = `state.progression.parkingTier` (base 1); `HireStaff` = sum of `state.staff[role]` over `GameConfig.Staff.Roles` (base 0); `LotExpansion` = `state.progression.lotExpansion` (base 0); `HqLevel` = `state.progression.hqLevel` (base 1). Non-number values read as `base`.
Save field: `state.onboarding.goalStep`: integer `0..#Ladder` = number of goals collected; `nil` allowed in validate (filled on load). Current goal = `goalStep + 1`; `goalStep == #Ladder` → ladder done.
History kind: `"GoalReward"` (`BusinessState.record`).

## Steps
1. **GameConfig**: add `GameConfig.Goals` above.
2. **`src/shared/GoalLadder.lua`** (`--!strict`, requires `GameConfig` only):
   - `GoalLadder.KINDS: { [string]: { base: number } }` for the 5 kinds.
   - `GoalLadder.count(): number` = `#GameConfig.Goals.Ladder`.
   - `GoalLadder.have(state, kind: string): number`.
   - `GoalLadder.met(state, index: number): boolean` = `have >= target`.
   - `GoalLadder.stepOf(state): number` = `onboarding.goalStep` if a valid integer, else 0.
   - `GoalLadder.normalize(state)`: only when `type(state.onboarding) == "table"` and `goalStep == nil`: `goalStep` = count of leading met goals (loop from 1 while `met`). Never touches cash.
   - `export type View = { step: number, count: number, kind: string, textKey: string, have: number, base: number, target: number, rewardCash: number, complete: boolean }`; `GoalLadder.view(state): View?`: nil when `stepOf == count`; else the goal `stepOf+1`, `have` clamped to `[base, target]`, `textKey = "hudGoal" .. kind`, `complete = met`.
   - `GoalLadder.claim(state, step: number): (boolean, any)`: `stepOf == count` → `false, "GoalsDone"`; `step ~= stepOf + 1` → `false, "GoalStale"`; not met → `false, "GoalNotReady"`; else `onboarding.goalStep = step`, return `true, { step = step, cash = rewardCash }`. No cash change here.
   - `GoalLadder.fraction(view: View): number` = `math.clamp((have - base) / math.max(1, target - base), 0, 1)`.
   - `GoalLadder.isStep(value): boolean`: nil or integer `0..count`.
3. **BusinessState**: require `GoalLadder`. `new()`: `onboarding` gains `goalStep = 0`. Current-schema load block: call `GoalLadder.normalize(state)` after `DayCycle.normalize(state)`. Legacy v1 path: call `GoalLadder.normalize(state)` right after its `state.onboarding = …` line. `isOnboarding`: add `and GoalLadder.isStep((value :: any).goalStep)`; extend its comment ("CM2-ONB4: optional goalStep, no bump"). `SCHEMA_VERSION` unchanged.
4. **Protocol**: `Protocol.Actions.GoalClaim = "Goal.Claim"` (comment `-- CM2-ONB4`), in the action set. Validate branch: `hasOnlyKeys(payload, { step = true })` else `"UnexpectedField"`; `step` not `isFiniteInteger` or `< 1` or `> #GameConfig.Goals.Ladder` → `"InvalidGoal"`.
5. **CompanyQuests** mixin: `function CompanyStateService:_claimGoal(state, payload): (boolean, any)`: `GoalLadder.claim(state, payload.step)`; on ok `state.cash += reward.cash`, `state.revenue` untouched (as quest rewards), `BusinessState.record(state, "GoalReward", reward.cash)`, return `true, { step = reward.step, cash = reward.cash, nextStep = reward.step + 1 }`. `function CompanyStateService:goalView(state)` = `GoalLadder.view(state)`.
6. **CompanyStateService**: `MEMBER_ACTIONS[Protocol.Actions.GoalClaim] = true`; `_dispatch` branch `elseif action == Protocol.Actions.GoalClaim then succeeded, result = self:_claimGoal(state, payload)` next to Quest.Claim; summary data `goal = self:goalView(state), -- CM2-ONB4` next to `quests`. Revision, dirty, recentRequests and limiter come from the existing generic path (as Quest.Claim).
7. **UiTheme**: `UiTheme.GoalBar = { height = 6, bottom = 5, right = 10, textLeft = 44 }` (PROVISIONAL). `function UiTheme.goalBar(cardW: number, cardH: number): Box` → box in the card's padded content coordinates: `x = 0`, `y = cardH - bottom - height`, `w = math.max(0, cardW - textLeft - right)`, `h = height`. `UiTheme.goalTextBottom(): number` = `height + bottom + 2` (13).
8. **Localization** (en / de): `hudGoalSellTrees` "Sell %d trees" / "Verkaufe %d Bäume"; `hudGoalParkingTier` "Add a parking spot" / "Neuer Parkplatz"; `hudGoalHireStaff` "Hire a helper" / "Stell einen Helfer ein"; `hudGoalLotExpansion` "Grow your lot" / "Vergrößere dein Gelände"; `hudGoalHqLevel` "Upgrade your HQ" / "Baue dein HQ aus"; `hudGoalCollect` "Collect $%s!" / "Hol dir $%s!".
9. **UiController** (goal card; the local `GOAL_TEXT_LEFT` (44) becomes `UiTheme.GoalBar.textLeft`):
   - Create `GoalBar` (Frame, `UiKit.Colors.ListWell`, no border, `UICorner` 3 px, hidden, child of `goalSlot`) with child `GoalFill` (Frame, `UDim2.fromScale(fraction, 1)`, `UiKit.Colors.Valid`, `Gold` when complete). In `onLayout` after placing `goalSlot`: place `GoalBar` from `UiTheme.goalBar(layout.toast.w, layout.toast.h)`.
   - State: `local questLine: string? = nil` (from `questPanel.onGoal`), `local ladderGoal: any = nil` (from `response.data.goal` in `refreshSummary`, set to nil in the ActiveSaveId reset), `local goalClaiming = false`.
   - `computeGoal()` sets `goalLine`: if `ladderGoal` is a table: complete → `localizedFormat("hudGoalCollect", UiTheme.formatMoney(ladderGoal.rewardCash))`; else kind `SellTrees` → `localizedFormat("hudGoalLine", localizedFormat("hudGoalSellTrees", target), localizedFormat("questProgress", have, target))`, other kinds → `localized(ladderGoal.textKey)`; bar visible, `goalInset.PaddingBottom = UDim.new(0, UiTheme.goalTextBottom())`, fill from `GoalLadder.fraction`. Else `goalLine = questLine`, bar hidden, `PaddingBottom` 0. Then `updateGoal()`. Called from `questPanel.onGoal` and `refreshSummary`.
   - `goalSlot` activation: ladder goal complete and not `goalClaiming` → `goalClaiming = true`; `UiKit.request(remote, "Goal.Claim", { step = ladderGoal.step })`; ok → `pendingFirstSale = response.data.cash` (the next summary rolls the cash figure, as the first sale), `FirstSaleBurst.burst(gui, cashPill.frame)`; always `goalClaiming = false; task.spawn(refreshSummary)`; errors show nothing. Ladder goal in progress → nothing. No ladder goal → `UiKit.pressRail("QuestsButton")` (today's behaviour).
   - Studio hook `UiKit.setStudioAction("goalcard", …)` → `{ ok = true, visible = goalSlot.Visible, text = goalSlot.Text, bar = GoalBar.Visible, fill = <fill scale X> }` for the playtest.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| GoalLadder_Test | ladder config is valid | 8 goals; every kind in `KINDS`; integer `target > base`; `rewardCash` positive integers; `SellTrees` targets strictly increasing |
| GoalLadder_Test | fresh save shows goal 1 | `BusinessState.new()`: view step 1, `SellTrees`, have 0, target 3, not complete; `fraction` 0 |
| GoalLadder_Test | progress and fraction | sales 2 → have 2, fraction 2/3; parkingTier 1 → fraction 0, 2 → 1; have clamped to target at sales 99 |
| GoalLadder_Test | claim errors | not met → `GoalNotReady`; step 2 while current 1 → `GoalStale`; `goalStep = 8` → `GoalsDone`, view nil; state unchanged on every error |
| GoalLadder_Test | claim advances once | sales 3: claim 1 → `{step 1, cash 150}`, `goalStep` 1; claim 1 again → `GoalStale`; no cash field touched |
| GoalLadder_Test | normalize skips met goals without pay | `goalStep` nil, sales 20, parkingTier 2, staff 0 → 3, cash unchanged; nil with sales 0 → 0; existing 1 kept |
| BusinessState_Test | goalStep validation | nil and 0..8 valid; -1, 9, 1.5, "1" invalid |
| SaveMigration_Test | old save gets goalStep on load | schema-25 and schema-26 records without `goalStep`, sales 5 → loads, `goalStep` 1, cash unchanged |
| Protocol_Test | Goal.Claim payload | `{step=1}` ok; `{step=0}`, `{step=9}`, `{step=0/0}`, `{step="1"}` → `InvalidGoal`; extra key → `UnexpectedField` |
| CompanyStateService_Test | Goal.Claim pays once | fresh save, sales set 3: claim +$150, history `GoalReward` 150, revision +1; same requestId → `DuplicateRequest`, cash once; new id → `GoalStale`; non-member → `Forbidden` |
| CompanySummaryProtocol_Test | summary carries goal | fresh save: `goal.step` 1, `goal.rewardCash` 150; `goalStep` 8 → `goal` nil |
| UiTheme_Test | goal bar fits the card | desktop 1920x1080 and phone 844x390 `hudLayout(m,0).toast`: bar inside the card content, `w > 0`, bottom ≥ 0; `goalTextBottom()` 13 leaves ≥ 28 px text height |
| GameConfig_Test | Goals present | `GameConfig.Goals.Ladder[1]` = SellTrees 3 / 150 |
| Localization_Test | goal keys exist | en and de for `hudGoal..kind` of every ladder kind and `hudGoalCollect` (word limit covered by the `hudGoal` prefix) |

## Playtest (Studio, via playtester)
Studio **now** (money and save data). Smoke run + step 90; full run once (new runner step file). Then the UI probe.
New `Steps/Goals.lua`, step **90 GOAL_LADDER** (deps `{ "03" }`; NET1 took 88/89):
1. `deleteLeftover(ctx.SAVE_T)`, `tutorialOffer {offered=false}`, `Save.Create` + `playSave` as step 85; `t0 = os.clock()`. Summary `goal` = step 1, `SellTrees`, have 0, target 3. `Goal.Claim {step=1}` → `GoalNotReady`, cash unchanged.
2. `placeOne(R.userId, 1)` three times; loop: poll for a `CheckingOut` customer on the plot (as step 85.5), `serveCounter()`, until `snap(R.userId).sales >= 3`; then `orderTrees(R.userId, 1)` (tutorial Done) — overall poll limit 300 s from `t0`.
3. Summary `goal.complete` true. `Goal.Claim {step=1}` (id A) → ok, `data.cash` 150, cash +150 exactly; record `elapsed = os.clock() - t0`; check `elapsed <= 300` and print it in the PASS detail (acceptance (b)).
4. Replay id A → `DuplicateRequest`, cash unchanged; new id `{step=1}` → `GoalStale`; `{step=2}` → `GoalNotReady`.
5. `flush`, `rejoin`: `snap().onboarding.goalStep` 1, cash equal, summary `goal.step` 2 (`ParkingTier`).
6. Client: `goalcard` hook → `visible` true, text "Add a parking spot", `bar` true, `fill` 0.
UI probe (`probe`, as CM2-UIHALF/PLAQUE) with that card shown: 0 hits on desktop 1920x1080 and phone 844x390.

## Acceptance
- Checks: `lune run tools/check.luau` green; expected tests = the count after NET1 lands **+14 passed / +14 run**; `lune run tests/tools/ui_scan.luau` 0 hits.
- (a) The card shows one ladder goal with text and progress bar from `GameConfig.Goals`; progress and claims are server-side.
- (b) Step 90: goal 1 collected ≤ 300 s after `Save.Create`; claim idempotent (replay, stale, rejoin).
- (c) Probe 0 desktop and phone; headless ladder and claim tests; Studio step 90 and full run PASS.
- Old saves load, `SCHEMA_VERSION` unchanged, normalize pays nothing.

## Out of scope
Species gating; non-cash rewards; funnel events for goals; a goals list; QuestPanel or tutorial changes; ONB5.

## Amendment 1 (2026-12-03, step 90 FAIL)
**Cause: step setup, not the target.** A fresh save has parking tier 1 = **one** space. Step 90 serves at the counter but never carries, nets (NET1) and loads the sold tree, so the first buyer's car keeps the only space and no next customer can reach the counter ("no CheckingOut customer, 2 sales after 300 s"). The smoke failure is the 300 s smoke step budget (`RunPlaytest` smoke = 300 s), which step 90's own 300 s limit plus setup always exceeds. **Decision: keep `GameConfig.Goals.Ladder[1].target = 3`** (= the 3 starter trees); no config change.
Fix steps (only `tests/studio/Playtest/Steps/Goals.lua`):
1. Take `findOrder`, `net`, `orderPart`, `prompt`, `teleport` from `ctx`.
2. Local `deliver(before: any)`: the order is the one in `snap(R.userId).customerOrders` whose `orderNumber` is not in `before.customerOrders` (the sale just made). Then, as `Npc.lua` `loadAndAwaitDeparture`: poll ≤ 3 s for `orderPart(R.plotId, "PickupTree_" .. n)`; `teleport` + `prompt("carry", n)`; `net(n)`; `teleport(orderPart(R.plotId, "CustomerCar_" .. n))` + `prompt("load", n)`; `check(findOrder(snap(R.userId), n) == nil, ...)`.
3. In the sale loop: `local before = snap(R.userId)`; `local served = serveCounter()`; `check(served == "served", "counter checkout returned " .. served)`; `deliver(before)`. Everything else in parts 1-5 unchanged.
4. Client reading while the state is live: after part 5 (rejoin, goal step 2), if `ServerStorage:GetAttribute("PlaytestHoldGoalCard") == true`: set `ServerStorage` attribute `PlaytestGoalCardReady = true`, `poll` ≤ 90 s for `PlaytestGoalCardRead == true` (no fail on timeout; append " goalcard not read" to the PASS detail), then set both attributes to nil before cleanup. Without the hold attribute nothing waits.

Playtest (playtester): set `ServerStorage.PlaytestHoldGoalCard = true`; run `runPlaytest { mode = "full", only = { "90" } }` (600 s budget; never smoke for 90); when `PlaytestGoalCardReady` is true, invoke client hook `goalcard` → expect `{ visible = true, text = "Add a parking spot", bar = true, fill = 0 }`; set `PlaytestGoalCardRead = true`; then clear `PlaytestHoldGoalCard`. Then one full run (step 90 PASS, detail shows elapsed ≤ 300 s).
**Fallback, decided now:** if the only failing check left is `elapsed > 300` (everything else passes), set `Ladder[1].target = 2`, change the step's expected `target == 3` and the loop to 2 sales, update `GoalLadder_Test`/`GameConfig_Test` values to 2 (counts unchanged), and re-run step 90; no new plan round.
Expected checks: headless count unchanged, **1161/1161**; `ui_scan` 0. Phone probe stays blocked by PC-14 (record BLOCKED, not PASS).

## Amendment 2 (2026-12-03, goalcard visible=false, 280 s)
**Cause of `visible = false`: by design, not a card bug.** `updateGoal` hides the card while a modal is held (`UiKit.heldModal() ~= nil`, kid-simple "one thing at a time"). Part 5's `rejoin` is a save load in the own hub, so the daily reward window opens once (QuestPanel auto-open, KID2 Amendment 3) and holds a modal. In addition the read came after the 90 s hold, when cleanup had already switched back to save A (an old save normalized to goal 2, so the same text, bar and fill 0). Text, bar and fill were right; only the gate was closed. No change to the visibility rule.
**Timing: apply the fallback now.** 280 s comes from teleporting test code; a real first-time player walks and reads, so 3 trees would land past 5 min. Set `GameConfig.Goals.Ladder[1].target = 2` (reward stays $150; the third starter tree is the next sale toward goal 3, 15 trees).
Fix steps:
1. `GameConfig.Goals.Ladder[1].target` 3 → 2. `GoalLadder_Test` and `GameConfig_Test` expect target 2 (fresh view `have 0, target 2`; "progress and fraction" uses sales 1 → fraction 1/2; claim-advances case uses sales 2). The `SellTrees` targets stay strictly increasing (2, 15, 50, 150).
2. `Steps/Goals.lua`: expect `goal.target == 2`; the loop runs to `sales >= 2`; place all 3 starter trees as now. Hold: 90 s → **180 s**.
3. `UiController` hook `goalcard`: the result also has `blockers = { ready = <CompanyReady>, text = goalLine ~= nil, hint = <hintBar visible>, modal = UiKit.heldModal() or false, details = detailsOpen, computer = UiKit.isComputerOpen(), hud = hud.Visible }`. With arg `"settle"`: first `UiKit.closeModals()`, `UiKit.setComputerOpen(false)`, `setDetailsOpen(false)`, `updateGoal()`, then read. No other arg changes state.
Re-check (playtester): set `PlaytestHoldGoalCard`; run `{ mode = "full", only = { "90" } }`; **as soon as** `PlaytestGoalCardReady` is true, and before any probe or screenshot, invoke `goalcard` with `"settle"` → expect `visible = true`, text "Add a parking spot", `bar = true`, `fill = 0`, and every `blockers` entry clear (`ready`, `text`, `hud` true; others false). Then the desktop probe and screenshot, then set `PlaytestGoalCardRead = true`. Step 90 PASS with elapsed ≤ 300 s in the detail (expected well below 280 s). Then one full run.
Expected checks: headless count unchanged, **1161/1161**; `ui_scan` 0; phone probe BLOCKED (PC-14).
