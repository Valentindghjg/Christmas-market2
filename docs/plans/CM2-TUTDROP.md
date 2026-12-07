# CM2-TUTDROP — First tutorial step everyone finishes (Stock first, Order last)

By `planner-high` 2026-12-07 for `main` edb2288c. Implementer `implementer-opus`; playtester; reviewer. Pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.
Freeze exception (onboarding bug fix): allowed during the ad, straight to `main` after Studio PASS. **No schema bump** (no new persisted field; step values unchanged).

## Goal
A new save starts on the starter trees ("Walk to your trees!"), sells its first tree, nets and loads it, and only then orders ("Order more trees!", first order still instant). The Order step's GUI pointer is big, pulsing and always on screen at 666x374.

## Source of truth
Base-chat binding decision 2026-12-07 (relayed by the coordinator; the reviewer logs it in DECISION_LOG, it supersedes CM2-TUT5 R2 step order). Owner funnel data 2026-12-07 14:00 (Creator Hub, 7 days). Plans CM2-TUT5 (R1-R5), CM2-ONB3, CM2-ONB1. PRODUCT_SPEC "Kid-simple UI" rule 6.

## Findings (code-proven unless marked)
**Q1 Skip and funnel.** `OnboardingFunnel.lua:221-227`: on `TutorialStep = "Skipped"` (changed) it logs the custom event `TutorialSkipped` and sets `record.stopped = true`; `_active` (`:111-117`) then returns nil, so that player logs no later step (no Stock, Checkout, First sale, Done) in this session. Skippers therefore count as losses at their current step (mostly "Order"). Size unknown: the owner reads the `TutorialSkipped` custom event count. Skip needs two taps (arm + confirm within 3 s, `Tutorial.client.lua:563-592`). Also: the funnel counts the **first session only** (`main.server.lua:1867` `begin(player, profile.tutorialOffered ~= true)`); a player who leaves at Order and finishes on a later visit never appears.
**Q2 Why new saves start at Order.** `PersistenceService.lua:119-124`: `grantStarter` puts 3 trees in a bay and sets `firstDeliveryInstant`, then `Tutorial.new(true)` returns `Tutorial.Steps[1]` (`Tutorial.lua:34`), which CM2-TUT5 R2 made `"Order"` on purpose (owner feedback 2026-12-05: teach the whole loop from the computer); R3 kept the trees. So it is intended by TUT5, not a code bug; the schema-25 comment (`BusinessState.lua:543-552`) is the older ONB3 migration and is still correct for schema-24 records. The design contradiction (trees in the bay, but told to walk to the computer and buy more) is the defect this plan fixes.
**Funnel caveats.** (a) Catch-up: placing a starter tree on Order jumps to Checkout (`Tutorial.advance`, TUT5 R3), so "Tutorial: Stock" is never logged for those players; the Order→Stock drop overstates the loss, but Checkout = 9 of 48 shows that most of the loss is real. (b) The live build before the RC10 publish (2026-12-06 ~17:00 CET) used the pre-TUT5 numbering (5 Stock, 6 Checkout, 7 First sale, 8 Order, 9 Done); Creator Hub likely groups by step number, so the 7-day window mixes two meanings for steps 5-9 (PROVISIONAL, how Creator Hub groups is not verified).

**UI path today (new phone player, step Order):** spawn at lot → "Walk to your computer!" + world arrow/trail → walk to `ComputerSpot` → tap prompt "Use computer" (1) → tray: "Tap Lot Manager!" + 44-px arrow (2) → Lot Manager opens, **hint text hidden** (`TutorialHint.lua:89-92`, bar false), arrow only → "Add recommended (77)" (3) → "Place order" (4), spends 77 of 84 starting cash → delivery instant (`BusinessState.deliverySecondsFor`, wait 0 s) → step Stock → close Lot Manager (5), close tray (6) → walk to bay, Stock prompt, place (7-8). Walking plus at least 6 taps across 3 unfamiliar screens before any reward; waiting is 0 s.

**Cause ranking** (for the 48 → 15 → 9 drop):
1. **High, code-proven:** the first step is the hardest and least motivated one: leave the visible trees, 3 UI layers, at least 4 taps to order, no hint text inside the Lot Manager, all cash spent before the first sale.
2. **Medium, unverified (Studio):** pointer on phone: the GUI arrow is always placed right of the target (`Tutorial.client.lua:369`) with no screen-edge flip, no clamp, no scroll-into-view; `shown()` checks only `Visible`, so on 666x374 the arrow or a scrolled-out "Add recommended"/"Place order" can be off screen.
3. **Medium, measurement:** catch-up skips the Stock log, and the pre-RC10 numbering is mixed in (caveats a, b): the real Order loss is smaller than −69 %, but Checkout 9/48 confirms a large real loss.
4. **Low-medium, unknown size:** skippers stop logging (Q1). The owner reads the `TutorialSkipped` count.
5. **Low:** popups. Community, Offer and Welcome back are gated during the tutorial (`CommunityPopup.client.lua:195`, `OfferPopup.client.lua:314`, `ReturnPanel.lua:229`); VIP opens only from its prompt; any other held modal hides the hint (`TutorialHint.lua:85-87`).
6. **Excluded:** the delivery wait (the first order is instant) and the money (the recommended order of 77 fits 84).
Context: FirstSessionTime −65 % from 1 to 3 min is general ad-traffic churn; it caps any fix's gain.

## Implementer tier
Tier: L. Reason: an onboarding bug whose cause was unknown; saved tutorial state gets a load normalizer; step order semantics change.

## Skill checks
- data: no schema bump; normalizer idempotent, runs on every load, writes only `tutorial.step` to an existing valid value; `validate` passes; roll forward only (an older build reads a final `Order` as step 1, harmless).
- gui: phone first (666x374 landscape); place the arrow by measured `AbsolutePosition`/`AbsoluteSize`, inside the ScreenGui; nothing over the hint bar; the client never sets the step.
- input: Skip unchanged (two taps); GUI pointers never block input (`Active`/`Interactable` false).
- localization: every string a key, en + de, ≤ 5 words.
- motion: pulse off under `ReducedMotionEnabled` (as the world-arrow bob).
- evidence: never claim the 666x374 hand-play unless it was run.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/Tutorial.lua` | Change | step order, header comment |
| `src/shared/BusinessState.lua` | Change | `normalizeTutorialOrder` + call in migrate |
| `src/shared/TutorialHint.lua` | Change | Order far row key; `arrowPlacement`, `scrollDelta` |
| `src/client/Tutorial.client.lua` | Change | side-aware arrow, pulse, scroll into view, hook fields |
| `src/shared/UiTheme.lua` | Change | `TutorialBar` values |
| `src/shared/Localization.lua` | Change | 3 keys, en + de |
| tests (see Tests) | Change | expectations for the new order |
| `tests/studio/Playtest/Steps/Tutorial.lua`, `Steps/Funnel.lua`, `Steps/Onboarding.lua` | Change | steps 54, 55, 80, 85; new step 118 |

`OnboardingFunnel.lua` needs **no code change**: `buildSteps` derives from `Tutorial.Steps`.

## Data and config
- `Tutorial.Steps = { "Stock", "Checkout", "Net", "Load", "Order", "Done" }`. `EventStep` and `MinStep` unchanged (`Ordered` min `Order` now means: an early order never advances; `Loaded` on Net/Load → `Order`).
- `UiTheme.TutorialBar` (PROVISIONAL): `arrowSize = 56` (was 44); new `arrowGap = 4`, `edgeMargin = 4`, `pulseSeconds = 0.8`, `pulseStrokeMin = 3`, `pulseStrokeMax = 6`, `pulseStrokeStill = 4`, `pulseNudge = 8`, `scrollPad = 12`.
- Localization (en / de): `tutorialOrderMore` "Order more trees!" / "Bestell mehr Bäume!"; `tutorialArrowRight` "▶" / "▶"; `tutorialArrowUp` "▲" / "▲". `tutorialComputer` stays (unused by the hint table; not removed).
- Onboarding funnel (analytics; R5 precedent): 5 Tutorial: Stock, 6 Tutorial: Checkout, 7 First sale, 8 Tutorial: Net, 9 Tutorial: Load, 10 Tutorial: Order, 11 Tutorial done. Steps 1-4 and 11 keep their numbers and names; `FirstSession` and `FirstSessionTime` funnels unchanged (append-only kept). Comparability: the reviewer records the publish time in DECISION_LOG as the funnel cut line; compare windows that start after it.

## Steps
1. **`Tutorial.lua`**: `Steps` as above; header comment: "CM2-TUTDROP (base chat 2026-12-07): Stock -> Checkout -> Net -> Load -> Order -> Done; the starter trees come first, the first order (still instant) comes last." No other function changes.
2. **`BusinessState.lua`**: new `function BusinessState.normalizeTutorialOrder(state): boolean`. If `Tutorial.isValid(state.tutorial)`, `state.tutorial.step == "Order"`, `state.tutorial.skipped == false`, `(state.sales or 0) == 0`, `type(state.onboarding) == "table" and state.onboarding.firstDeliveryInstant == true`, and `Receiving.storedTotal(state) > 0` → set `state.tutorial.step = "Stock"`, return true; else false. Comment: "CM2-TUTDROP: a TUT5-era new save still on its first step Order (never sold, never ordered, starter trees in a bay) starts at Stock; a save that reached the final Order has sold." Call it right after `Tutorial.reconcile(state)` (~l. 627). The schema-24 → 25 branch (`:541-553`) stays as it is.
3. **`TutorialHint.lua`**:
   - Order row (`:38-45`): the last line becomes `row("tutorialOrderMore", "Computer", nil, true)`; the computerOpen and nearComputer rows stay.
   - New exported types `Box = { x: number, y: number, w: number, h: number }`, `Placement = { x: number, y: number, side: "right" | "left" | "below" }`.
   - `TutorialHint.arrowPlacement(target: Box, screenW: number, screenH: number, size: number, gap: number, margin: number): Placement`. Right: `x = t.x + t.w + gap`, ok if `x + size <= screenW - margin`. Else left: `x = t.x - gap - size`, ok if `x >= margin`. Else below: `x = clamp(t.x + t.w/2 - size/2, margin, screenW - size - margin)`, `y = t.y + t.h + gap`. For right and left `y = t.y + math.floor((t.h - size) / 2)`. For every side `y = clamp(y, margin, screenH - size - margin)`. Use `math.max(margin, …)` when the upper bound is below margin.
   - `TutorialHint.scrollDelta(itemMin: number, itemMax: number, viewMin: number, viewMax: number, pad: number): number`: 0 if `itemMin >= viewMin and itemMax <= viewMax`; `itemMin - viewMin - pad` if `itemMin < viewMin`; else `itemMax - viewMax + pad`.
4. **`Tutorial.client.lua`**:
   - `placeOverlays`: `TutorialHint.arrowPlacement({x,y,w,h of target relative to gui}, gui.AbsoluteSize.X, gui.AbsoluteSize.Y, BAR.arrowSize, BAR.arrowGap, BAR.edgeMargin)`. Glyph by side: right `tutorialArrow` (◀), left `tutorialArrowRight` (▶), below `tutorialArrowUp` (▲); set `arrow.Text` only when the side changes. Pulse `p = 0.5 + 0.5 * math.sin(2 * math.pi * os.clock() / BAR.pulseSeconds)`: offset `BAR.pulseNudge * p` toward the target (right: −x, left: +x, below: −y); `stroke.Thickness = BAR.pulseStrokeMin + (BAR.pulseStrokeMax - BAR.pulseStrokeMin) * p`. Under `reducedMotion()`: no offset, `stroke.Thickness = BAR.pulseStrokeStill`. Applies to every GUI target (Lot Manager button, Supplier tab, Add recommended, Place order, Close).
   - `setGuiTarget`: when `target ~= nil` and differs from the previous `guiTarget`, call local `scrollIntoView(target)` once: nearest ancestor `ScrollingFrame` below the LayerCollector; `dy = scrollDelta(target top, bottom, frame top, bottom, BAR.scrollPad)`, `dx` the same on X; new `CanvasPosition` clamped to `0 … max(0, AbsoluteCanvasSize − AbsoluteWindowSize)` per axis; nothing if no ScrollingFrame or both deltas 0. Once per target change only, so the player can scroll away.
   - The hook `tutorialHint` adds `arrowSide` (string or nil) and `arrowInside` (true if the visible arrow's box lies within `gui.AbsoluteSize`; nil when no arrow).
   - Header comment line for CM2-TUTDROP.
5. Nothing else: the server events, `CompanyTutorial`, the popup gates and the `Starter` offer moment at completion stay. `resetTutorialForTest` now returns `"Stock"` by itself.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| Tutorial_Test | existing tests updated | `new(true).step == "Stock"`; full chain Stocked→Sold→Netted→Loaded→Ordered ends `Done`, not skipped; Loaded on Net → `Order` |
| Tutorial_Test | early order never advances (rename/extend) | Ordered on Stock, Checkout, Net, Load → false, step unchanged; Ordered on Order → Done |
| Tutorial_Test | catch-up (update) | Stocked on Stock → Checkout; Sold on Stock → Net |
| Onboarding_Test | TUT5-era Order save starts at Stock (new) | step Order, sales 0, instant true, 3 stored → `Stock`, true; second call false (idempotent); `validate` ok |
| Onboarding_Test | final Order is kept (new) | sales 1 → Order; instant false → Order; stored 0 → Order; skipped/Done → unchanged; each returns false |
| Onboarding_Test | migrates 24 to 25 | unchanged (busy record: instant false → stays Order) |
| TutorialHint_Test | Order row (update) | far → `tutorialOrderMore`/`Computer`; near/open rows unchanged |
| TutorialHint_Test | arrowPlacement (new) | right fits; right edge → left; both blocked (wide target) → below, x clamped; y clamped top and bottom at 666x374 |
| TutorialHint_Test | scrollDelta (new) | inside 0; above negative incl. pad; below positive incl. pad |
| OnboardingFunnel_Test | steps (update) | 11 steps in the order of Data; FirstSale 7 after Checkout 6 |
| SaveSlotService_Test | `:748`, `:750` | `"Stock"` |

Update only tutorial-order expectations; OfferRotation and ReturnHooks use "Order" as an active step and stay.

## Playtest (Studio, via playtester)
Runner steps (hidden MCP Studio 602x721 can prove all of these): smoke run plus 54, 55, 80, 85, 118.
- **54 TUTORIAL_FLOW** rewrite: `setStep("Stock")` → `orderTrees` → still `Stock` → delivery → `placeOne(data.bay)` → `Checkout` → sale → `Net` → net → `Load` → load → **`Order`** (step and attribute) → `orderTrees` → `Done`, not skipped → rejoin `Done`; the Net-without-order and Stock-rejoin blocks and the Skip block stay.
- **55 TUTORIAL_FRESH**: both new saves `Stock` (was Order), 3 trees, flag set.
- **80 FUNNEL_FLOW**: await 5 (Stock) → `placeOne` → 6 → sale → 7 (First sale) → net → 8 → load → 9 → (10 Order is logged) → order → 11; `#onboarding == 11`.
- **85 ONB3_FIRST_CUSTOMER**: l. 62 expects `Stock`; the rest is unchanged (order on Net stays Net, dueIn 0).
- **118 TUTORIAL_STOCK_FIRST** (new, `Steps/Tutorial.lua`, deps `{ "02a" }`, server only): (1) delete `SAVE_T`, create and play it → step and attribute `Stock`, `storedTotal == 3`, `onboarding.firstDeliveryInstant == true`; (2) `setStep("Order")`, rejoin → `Stock` (normalizer); (3) `setStep("Order")` without rejoin → `orderTrees(R.userId, 1)` → `dueIn == 0`, step `Done`, not skipped; (4) `playSave(ctx.saveA)`, delete `SAVE_T`. Result string `"new save Stock with 3 trees; legacy Order -> Stock on rejoin; final order instant -> Done"`.
- MCP by hand, hidden 602x721: fresh save, hook `tutorialHint` → `Stock`, `tutorialStock`, `worldPart` the bay; `setStep("Order")`, open the computer → gui `LotManagerButton`, `arrowInside == true`; Lot Manager → guiTarget `AddRecommended` then `OrderTrees`, `arrowInside == true` each; one screenshot per pointer.
- **Owner, visible Studio "CM2 Phone 666x374" emulator (new PC entry):** a new save, touch only, no help, timer from the Join click: First sale ≤ **3:00**; then Net, Load, "Order more trees!", Lot Manager and Place order pointers visible and pulsing, the order arrives at once, "Tutorial done". Screenshots: Stock hint, Lot Manager arrow, Place order arrow. The hidden 602x721 Studio cannot prove the phone layout or real touch timing.

## Acceptance
- `lune run tools/check.luau` green (stylua, selene, headless, rojo build); test count = count before + the new tests above, 0 failed.
- Runner smoke + 54, 55, 80, 85, 118 PASS in MCP Studio; hook values as listed.
- Owner 666x374 hand-play: Join → First sale ≤ 3:00 without help, then Order with instant delivery → Done.
- Post-publish KPI (owner, Creator Hub, window from the publish): "Tutorial: Stock" counts ≥ 80 % of "At own lot", and "First sale" ≥ 40 %. A miss means a follow-up task, not a revert.
- **Before STARTERBOOST: yes.** Cheap (6 src files, no schema, remote, money or server-event change; about half a day), and STARTERBOOST's effect is read from this same funnel, so this fix should land first.

## Out of scope
New server steps; starter grant, starting cash, `FirstCustomerWaitSeconds`; hint text inside the Lot Manager (bar stays hidden, TUT5); popup gating; funnel rename; schema bump.

## Amendment 1
Also change `src/shared/LocalizationWinter.lua`: add the winter override `tutorialOrderMore = "Order more items!"` next to the existing `tutorialStock = "Walk to your items!"`. Reason: LocalizationWinter_Test "no tree or Christmas text in Winter" fails on the new key.
