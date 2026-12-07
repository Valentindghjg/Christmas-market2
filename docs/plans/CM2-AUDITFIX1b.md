# CM2-AUDITFIX1b — Tutorial hints that never lie, and a stock coach after the tutorial

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The tutorial hint always points to something that works (no soft lock after "Return tree", no false "trees are coming"), speaks device-neutral words, gives the Lot Manager a sentence, and after the tutorial a coach says "Stock your new trees!" while ordered trees wait in the bays.

## Source of truth
`docs/audit/CM2-AUDIT1.md` AU-01, AU-02, AU-06, AU-07, AU-09, AU-36 (A-01, A-02, A-06, A-07, A-08, A-10, C-03); base-chat ruling C-03 (text "Stock your new trees!"); DECISION_LOG 2026-12-07 TUTDROP (step order Stock, Checkout, Net, Load, Order). Depends on CM2-AUDITFIX1a (`PostTutorial`, `UiKit.postTutorialPhase`).

## Implementer tier
Tier: M. Reason: tutorial hint state machine plus a throttled coach state, client only, no schema or server change.

## Skill checks
- input: no "Tap" in hints shown on every device; device words come from the prompt or are neutral.
- gui: the hint bar over the open Lot Manager must not cover its arrow target (hook check below).
- localization: every new key has en and de within the class limits (prefix `tutorial` = toast, at most 5 words); Winter overrides where the text names trees or the net machine.
- luau: `TutorialHint` stays pure (no services), `--!strict`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/TutorialHint.lua` | Change | New rows, `coach` |
| `src/shared/UiTheme.lua` | Change | `TutorialCoach` constants |
| `src/client/Tutorial.client.lua` | Change | New inputs, coach path, hook fields |
| `src/shared/Localization.lua` | Change | Tutorial keys en and de |
| `src/shared/LocalizationWinter.lua` | Change | Winter tutorial overrides |
| `tests/studio/Cases/TutorialHint_Test.lua` | Change | New cases |
| `tests/studio/Cases/Localization_Test.lua` | Change | New keys in the tutorial key list, if the test lists keys |
| `tests/studio/Playtest/Steps/AuditFix.lua` | Change | Steps 121-123, helper `holdForPlaytester` |

## Data and config
- `UiTheme.TutorialCoach = table.freeze({ displayAtMost = 2, showSeconds = 20, cooldownSeconds = 90 })` (PROVISIONAL).
- Texts (en / de; Winter en override where given):

| Key | en | de | Winter en |
|---|---|---|---|
| `tutorialComputerPrompt` | Use the computer! | Benutz den Computer! | — |
| `tutorialOrder` | Open Lot Manager! | Öffne den Lot Manager! | — |
| `tutorialStockPrompt` | Stock your trees! | Stell deine Bäume auf! | Stock your items! |
| `tutorialPlace` | Pick a spot, then Place! | Platz wählen, dann Aufstellen! | — |
| `tutorialCheckoutWait` | Wait at the counter! | Warte an der Kasse! | — |
| `tutorialCheckout` | Check out the customer! | Kassier den Kunden ab! | — |
| `tutorialOrderCart` (new) | Add trees, then order! | Bäume rein, dann bestellen! | Add items, then order! |
| `tutorialCoachStock` (new) | Stock your new trees! | Stell deine neuen Bäume auf! | Stock your new items! |
| `tutorialNet` | (unchanged) | (unchanged) | Walk to the wrap machine! |
| `tutorialNetHold` | (unchanged) | (unchanged) | Hold to wrap it! |

## Steps
1. `TutorialHint.Input` gains `hasLotTree: boolean?`. `stepRow` changes:
   - **Stock**, no bay trees and nothing arriving (A-02): the Order rows: `computerOpen` → `row("tutorialOrder", nil, "LotManagerButton", true)`; `nearComputer` → `row("tutorialComputerPrompt", "Computer", nil, true)`; else `row("tutorialOrderMore", "Computer", nil, true)`. The two other Stock rows stay.
   - **Checkout** (A-01): `customerAtCounter` → `row("tutorialCheckout", "Counter", nil, true)`; else if `hasLotTree == false and hasBayTrees == true` → `row(if nearBay then "tutorialStockPrompt" else "tutorialStock", "Bay", nil, true)`; else `row("tutorialCheckoutWait", "Counter", nil, true)`.
2. `TutorialHint.pick`, held `"LotManager"`: step `"Order"` → `row("tutorialOrderCart", nil, "Supplier", true)` (A-07, was bar false); step `"Stock"` with no bay trees and nothing arriving → the same row; any other step → `row(nil, nil, "CloseLotManager", false)` as today.
3. `TutorialHint.coach(input: CoachInput, state: CoachState, now: number, config): Hint` (mutates `state`). `CoachInput = { phase: string, blocked: boolean, hasBayTrees: boolean, nearBay: boolean, displayTrees: number }`; `CoachState = { shownSince: number?, cooldownUntil: number }` (start `{ shownSince = nil, cooldownUntil = 0 }`); `config` = `UiTheme.TutorialCoach` passed by the caller.
   - `want = phase == "Free" and not blocked and hasBayTrees and displayTrees <= config.displayAtMost`.
   - not `want`: if `shownSince ~= nil` then `cooldownUntil = now + cooldownSeconds`; `shownSince = nil`; return hidden.
   - `now < cooldownUntil` → hidden. `shownSince == nil` → `shownSince = now`. `now - shownSince >= showSeconds` → `shownSince = nil`, `cooldownUntil = now + cooldownSeconds`, hidden.
   - else `row(if nearBay then "tutorialStockPrompt" else "tutorialCoachStock", "Bay", nil, true)`.
4. `Tutorial.client.lua` `hintInput`:
   - Stock also reads `computerOpen`, `nearComputer` and `parts.Computer` (as the Order branch).
   - Checkout also reads `bayTargets` (`hasBayTrees`, `nearBay`, `parts.Bay`) and `hasLotTree` = `plot.DisplayedTrees` has a `Model` child whose `Reserved` attribute is not true (false when the folder is missing).
   - New local `displayTrees(plot): number` = count of those unreserved models.
5. `Tutorial.client.lua` `refresh`: where it now calls `hideAll()` for a step that is not active, instead when the step is `"Done"` or `"Skipped"` run the coach: input `{ phase = UiKit.postTutorialPhase(), blocked = UiKit.heldModal() ~= nil or UiKit.isComputerOpen(), hasBayTrees, nearBay, displayTrees }`, `hint = TutorialHint.coach(input, coachState, os.clock(), UiTheme.TutorialCoach)`; a shown hint uses `showBar(localized(hint.key), false)` (no Skip) and `setWorldTarget(parts.Bay)`; else `hideAll()`. The Done text (`doneUntil`) still wins first. Reset `coachState` on a `CompanyReady` change.
6. Hook `tutorialHint` adds `skip = skipButton.Visible` and `barOverlapsTarget` = the bar's and `guiTarget`'s absolute boxes overlap (false when either is hidden).
7. Texts as in the table; new keys get a `-- CM2-AUDITFIX1b` comment.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `TutorialHint_Test.lua` | checkout without a lot tree | Checkout, no customer, `hasLotTree` false, bay trees → tutorialStock/Bay; near bay → tutorialStockPrompt; `hasLotTree` nil → tutorialCheckoutWait/Counter |
| `TutorialHint_Test.lua` | stock with nothing coming | Stock, no bay trees, no arrival → tutorialOrderMore/Computer; near → tutorialComputerPrompt; computer open → tutorialOrder + LotManagerButton; held LotManager → tutorialOrderCart + Supplier, bar true |
| `TutorialHint_Test.lua` | order window has a sentence | Order, held LotManager → key tutorialOrderCart, gui Supplier, bar true |
| `TutorialHint_Test.lua` | coach | Free + bay trees + 0 display → tutorialCoachStock/Bay; phase Toast → hidden; blocked → hidden; 3 display trees → hidden; shown from t = 0 to 19.9, hidden at 20 and at 109.9, shown again at 110; condition lost resets and starts the cooldown |
| `Localization_Test.lua` | (existing) | Limits and en/de parity green with the new texts |
| `LocalizationWinter_Test.lua` | (existing) | Green with the new overrides |

## Playtest (Studio, via playtester)
Helper in `Steps/AuditFix.lua`: `holdForPlaytester(tag)` sets ServerStorage `PlaytestAuditFixReady = tag`, waits until `PlaytestAuditFixRead == tag` or 90 s, then clears both. The playtester reads hook `tutorialHint` (after `goalcard` "settle" where noted) and sets `PlaytestAuditFixRead`.
1. **121 TUTORIAL_RETURN_RECOVER** (needs "02a"): fresh save T; place one starter tree with the action step 118 uses → step Checkout; return that tree with the request the stocking bar's `stockingStoreAction` button sends → hold "121": key tutorialStock or tutorialStockPrompt, world Bay, barVisible true.
2. **122 TUTORIAL_SOLDBACK_ORDER** (needs "02a"): fresh save T; sell back all bay trees with the request the Supplier sell-back button sends → hold "122a": key tutorialOrderMore, world Computer. Open the Lot Manager via hook `openmanager` "Supplier" → hold "122b": key tutorialOrderCart, gui Supplier, `barOverlapsTarget` false. Place an order with the cart action step 118 uses → expect bay trees within 10 s and step still Stock → hold "122c": key tutorialStock or tutorialStockPrompt.
3. **123 COACH_STOCK** (needs "02a"): fresh save T; `Tutorial.Skip`; wait 18 s → hold "123a" (playtester runs `goalcard` "settle" first): key tutorialCoachStock, world Bay, skip false. Wait 21 s → hold "123b": barVisible false.
4. Owner look-check (phone 666x374): the hint bar over the open Lot Manager on the Order step does not hide "Add" or "Place order".

## Acceptance
- Checks: `lune run tools/check.luau` green; test count = previous + the new cases.
- No tutorial state shows a hint that cannot be followed (121, 122 PASS); no "Tap" in the changed texts.
- After the tutorial the coach shows at most 20 s per 90 s, only with trees in the bays, at most 2 free display trees and no window open.

## Out of scope
The popup order (1a), the goal line (1c), other wording (1d-1f), server tutorial logic.

## Amendment 1 (CM2-AUDIT1 part B, B-06; planner-high 2026-12-07)
- B-06c: "Check out the customer!" showed 53 studs from the counter. `TutorialHint.Input` gains `nearCounter: boolean?`; Checkout with `customerAtCounter` true and `nearCounter == false` → `row("tutorialCheckoutGo", "Counter", nil, true)`; `nearCounter` true or nil → `tutorialCheckout` as before. `hintInput` Checkout sets `nearCounter = nearPrompt(<the CheckoutPrompt under CounterBase>)`.
- New key `tutorialCheckoutGo`: en "Go to the counter!", de "Geh zur Kasse!" (tutorial class, at most 5 words).
- Test: `TutorialHint_Test` "checkout far away": customer at counter, `nearCounter` false → tutorialCheckoutGo/Counter; true → tutorialCheckout.
- B-06a (no hint text while the stocking bar is docked) is by design: `tutorialBarLayout` hides the text when docked and the stocking bar shows its own hint. B-06b (the Lot Manager arrow covers "Clear") is later (CM2-ARROWCLEAR).
