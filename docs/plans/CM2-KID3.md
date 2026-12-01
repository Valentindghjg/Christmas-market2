# CM2-KID3 — Panels and text diet (check, toasts, tutorial, errors)

Planner: `planner` (Opus 5.5). Everything is decided; if something is missing, stop and report.

## Goal
Tutorial steps and toasts read at a glance (≤ 5 words), errors are short (≤ 8) with a red icon, and a headless check keeps the word limits.

## Source of truth
PRODUCT_SPEC "Kid-simple UI" rules 1, 2, 6, 7; DECISION_LOG "kid-simple UI", "UI structure follows the reference", "UI v3 HTML mockup approved" (2026-12-01).

**Scope cut (planner, 2026-12-01; the full ticket exceeds the M plan budget):**
- Accept (a) moves to **CM2-UIREF-LM**: mockup `#s4` has one row per size instead of S/M/L tabs; the demand icon, the "i" details and the Lot Manager tab texts go with it.
- Proposed follow-up **CM2-KID3b** (S, after KID3): panel hints and labels of shop, quests, Advent and Event (`shopDesc*`, `eventDesc*`, `adventHint`, `eventHint`, `dailyGroup*`, `shopPromptOpen`, `questsTitle`, `dailyClaim`, `eventTitle*`, `shopName*`, `shopLoading`) plus a LABEL ≤ 3 list.
- Proposed follow-up **CM2-KID3c** (S, after KID3): save, team, finder and teleport texts and errors; `plotPicker*`/`lotTap*` stay with CM2-SPAWN, which replaces them.
- Every deferred prefix sits in the check's `DEFERRED`; the owning task removes it. HUD structure: UIREF-HUD.

## Implementer tier
Tier: M. Reason: client UI in six scripts, a UiKit helper, 36 string pairs, a new check; no server, save, money, remote or purchase change.

## Skill checks
- gui: phone first; badge and padding keep text inside its box (probe 0); create once, toggle `Visible`; UI shows server state only.
- localization: every change in en and de; formats keep their `%` arguments in order and count.
- collaboration-mode: UI copy is low risk; PROGRESS records the scope cut.

## Files
| File | Change |
|---|---|
| `src/shared/Localization.lua` | Texts below, en and de, in place |
| `src/client/UiKit.lua` | New `UiKit.setStatusError` |
| `src/client/WorldLabels.client.lua` | Error toast badge |
| `src/client/QuestPanel.lua`, `AdventPanel.lua`, `EventShopPanel.lua`, `ShopPanel.client.lua`, `StockingMode.client.lua` | Call `setStatusError` |
| `tests/studio/Cases/Localization_Test.lua` | New test; line 412 expects the new `shopPassActive` |

## Texts (key: en / de)
Tutorial and toasts (≤ 5 words):
- tutorialCheckout: Sell at the counter / Verkaufe an der Kasse
- tutorialCheckoutWait: Wait at the counter / Warte an der Kasse
- tutorialDelivery: Trees are on the way / Bäume sind unterwegs
- tutorialDone: Well done! Lot open! / Super! Dein Platz ist offen!
- tutorialOrder: Open the Lot Manager / Öffne den Lot Manager
- tutorialPlace: Place the tree / Stell den Baum auf
- tutorialSkipFailed: Try again! / Nochmal versuchen!
- tutorialStock: Walk to the bay / Geh zum Abladeplatz
- adventGotBoost: Door %d: +%d min Cash Rush! / Türchen %d: +%d Min Cash Rush!
- adventGotBoostFull: Door %d: Cash Rush maxed! / Türchen %d: Cash Rush voll!
- adventGotDecor: Door %d: %s! In your crate. / Türchen %d: %s! In der Kiste.
- adventGotSpecial: Door %d: $%s, %d ★ and %s! / Türchen %d: %s $, %d ★ und %s!
- reviewGood: %s "Lovely tree!" #%d / %s „Schöner Baum!“ #%d
- reviewGreat: %s "Perfect tree!" #%d / %s „Perfekter Baum!“ #%d
- reviewNoTree: %s "No tree for me!" #%d / %s „Kein Baum für mich!“ #%d
- reviewSlowService: %s "Too slow!" #%d / %s „Zu langsam!“ #%d
- reviewSlowTree: %s "Waited too long!" #%d / %s „Zu lange gewartet!“ #%d
- reviewVerySlow: %s "So much waiting!" #%d / %s „So lange gewartet!“ #%d
- orderPlacedToast: %d trees for $%d · %ds / %d Bäume für %d $ · %d s
- orderAcceptedTruck: Order for $%d. Truck coming! / Bestellung für %d $. Laster kommt!
- soldBackToast: Sold %d trees: +$%d / %d Bäume verkauft: +%d $
- shopThanks: Thanks! Added to your lot. / Danke! Auf deinem Platz.
- shopPassActive: Thanks! Pass active. / Danke! Pass aktiv.
- eventBought: %s bought! In your crate. / %s gekauft! In der Kiste.
- stockingStored: Back in the bay. / Zurück am Abladeplatz.

Stocking hints (≤ 6):
- stockingHintMouse: Click the ground, then Place / Boden klicken, dann Aufstellen
- stockingHintTouch: Tap the ground, then Place / Boden tippen, dann Aufstellen
- stockingRowHint: Up to %d in a row / Bis zu %d in einer Reihe
- stockingStoreHint: Tap a tree, then Return tree / Baum tippen, dann Baum zurück
- breakAreaHint: Tap a spot, then Place / Stelle tippen, dann Platzieren

Errors (≤ 8):
- rewardErrorFailed: Oops! Try again. / Hoppla! Nochmal versuchen.
- shopErrorUnavailable: Shop closed. Try later. / Shop zu. Später versuchen.
- stockBayChanged: Bay changed. Open it again. / Platz geändert. Neu öffnen.
- stockKeepClear: Keep this area clear / Diesen Bereich freihalten
- stockNoBay: No bay free. Stock trees first. / Kein Platz frei. Erst Bäume aufstellen.
- stockNotEnough: Not enough trees here / Nicht genug Bäume hier
- stockPlacementLimit: Your lot is full / Dein Platz ist voll
- stockReserved: A customer picked this tree / Ein Kunde hat ihn ausgesucht
- wrongCar: Tree #%d goes to car #%d / Baum #%d gehört zu Auto #%d

## Steps
1. **Localization.lua:** replace the values above, keys unchanged (planner-checked with the test's counter and classes: 0 violations).
2. **UiKit:** `function UiKit.setStatusError(label: TextLabel, isError: boolean)`. On the first `true`: child `ErrorBadge` = `UiKit.iconBadge(label, "close", 20, "Red")`, `AnchorPoint (0, 0.5)`, `Position UDim2.new(0, 0, 0.5, 0)`; padding: if the label has no `UIPadding`, create one named `ErrorPad`; else use the existing one and store its `PaddingLeft.Offset` once in attribute `ErrorPadBase`. Every call: badge `Visible = isError` (if it exists); `PaddingLeft = base + (isError and 26 or 0)` (base 0 for `ErrorPad`). `false` before any `true` does nothing.
3. **WorldLabels toast:** second badge `toastErrorBadge = UiKit.iconBadge(toast, "close", 28, "Red")`, Name `ErrorBadge`, Position (8, 8), Visible false. `showToast(text: string, isError: boolean?)`: `toastErrorBadge.Visible = isError == true`, `toastBadge.Visible = not toastErrorBadge.Visible`. Local `ERROR_TOAST_KEYS = { handsFull = true, wrongCar = true, outOfReach = true, alreadyCarried = true }`; Notify passes `ERROR_TOAST_KEYS[message.key] == true`; like errors `true`, `likeSent` `false`.
4. **Panel status lines:** after every `status.Text` assignment call `UiKit.setStatusError(status, isError)`. QuestPanel: `finishClaim(text: string, isError: boolean)`, the two `errorText(...)` calls `true`, the others `false`; lines 463, 486 `false`. AdventPanel 217 `false`, 219 `true`, 238 `false`. EventShopPanel 262 `false`, 266 `true`, 291 `false`. ShopPanel 245, 271, 305 `false`; 248, 277 `true`.
5. **StockingMode:** `showResult(current, text, isError: boolean?)` sets `current.resultError = isError == true` (session field `resultError = false`); calls at 488 and 811 pass `true`. In `render` a local `errorShown` is true when `reasonText` comes from `errorText(code)` (not fits), from `handsFull` (carrying), or from an active result with `resultError`; after `current.reason.Text = …` call `UiKit.setStatusError(current.reason, errorShown)`.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| Localization_Test | new "keeps panel texts within the kid-simple limits (CM2-KID3)" | `words` counter of the KID2 test moved to file scope, both tests use it. For every key in en and de, first class that matches: TOAST ≤ 5 = prefixes `tutorial`, `adventGot`, `dailyClaimed`, `review` + keys orderPlacedToast, orderAcceptedTruck, soldBackToast, shopThanks, shopPassActive, likeSent, eventBought, stockingStored, breakAreaMoved, stockingPlacedMany, stockingPlacedOne, questComplete; HINT ≤ 6 = prefix `stockingHint` + stockingRowHint, stockingStoreHint, breakAreaHint; `DEFERRED` (skipped; comment names the owner): UIREF-LM `addRecommended`, `cart`, `customerStatus`, `land`, `lotManagerTab`, `noFreeBay`, `notEnough`, `pricing`, `recommend`, `recentOrder`, `sellBack`, `staff`, `supplier`; KID3b `shopDesc`, `eventDesc`, `adventHint`, `eventHint`, `dailyGroup`, `shopPromptOpen`, `questsTitle`, `dailyClaim`, `eventTitle`, `shopName`, `shopLoading`; KID3c `save`, `team`, `finder`, `teleport`; SPAWN `plotPicker`, `lotTap`; `ALLOW = {}` (exempt keys, error or legal text only, each with a reason comment); every other key ERROR ≤ 8. Message `<lang> <key> has more than <n> words: <text>` |
| Localization_Test | "has the shop notice keys…" | expects "Thanks! Pass active." |

Fix any other test asserting an old text. Expected `963/963` (962 + 1); if the base differs, base + 1.

## Playtest (Studio now: visible launch change; queue > 4, so a batch run with every queued entry)
Smoke + T1-T4; skip the tutorial except in T2.
- T1 Server: `Remotes.Notify:FireClient(player, {key = "wrongCar", args = {3, 3}})` → `ChristmasMarketNotifications/Toast` "Tree #3 goes to car #3", `ErrorBadge` Visible, `Badge` hidden; then `soldBackToast` args {2, 40} → "Sold 2 trees: +$40", `Badge` Visible, `ErrorBadge` hidden. Screenshot.
- T2 Tutorial: save at step Order → HintBar "Walk to your computer"; at step Stock → "Walk to the bay".
- T3 Advent (live in December): press a locked door → status "This door opens on December N." with `ErrorBadge` Visible, text right of the badge; next success or Close hides it.
- T4 Phone 666x374 (`rbx-device-simulator-lua`, preset "CM2 Phone 666x374"): T1, T3; `probe ""` 0 with the toast and Advent open; screenshots.

## Acceptance
- `lune run tools/check.luau` PASS (stylua, selene, tests, rojo build).
- Tutorial and toasts ≤ 5 words; errors ≤ 8 with a red icon on toast, panel status and stocking line; en + de; the new check fails on a violation; desktop + phone screenshots, probe 0; `git diff --stat src/server` empty.

## Out of scope
Lot Manager layout and texts, demand icon, "i" details (UIREF-LM); shop, quest, Advent and Event panel texts (KID3b); save, team, finder texts (KID3c); HUD (UIREF-HUD); icons (UIREF-ICONS).

## Amendment 1 (2026-12-01, after Studio playtest)
Result: smoke 13/13, T1a, T1b, T2 Order PASS; desktop probe 0; T4 BLOCKED (PC-14). Both FAILs are **test-step errors**; the code stays as is. **No implementer fix steps**; tier M unchanged, no server change.

| FAIL | Cause | Decision |
|---|---|---|
| T2 Stock | `stepHint` (`Tutorial.client.lua` ~322) shows `tutorialDelivery` "Trees are on the way" until a bay has an enabled `StockBay` prompt; only then `tutorialStock`. The tester read the hint before the truck unloaded. | Correct behaviour; step rewritten below. |
| T3 Advent | Locked doors are `Active=false` by design (A1, label "N Locked"); no tap, no status. The `DoorLocked` text is reached when the server rejects an open request for a future door. Making locked doors tappable is a UX change outside KID3 (Advent texts are KID3b). | Step rewritten to the server path below. |

### Re-run (smoke + these steps only)
- **T2 Tutorial Stock:** save at step Order, place an order; while the truck drives, HintBar "Trees are on the way" (arrow at the arriving bay); after the truck unloads (bay `StockBay` prompt enabled) HintBar "Walk to the bay" with the arrow on that bay. Both PASS required.
- **T3 Advent (AdventPhase "Open"):** note `T = player:GetAttribute("AdventToday")` (T ≤ 23). In the **client** context run `game.Players.LocalPlayer:SetAttribute("AdventToday", T + 1)` (client-only, the server value is unchanged); open Advent; door T+1 is now active; press it → server returns `DoorLocked` → Footer.Status "This door opens on December T+1." with `ErrorBadge` Visible and the text right of the badge. Close and reopen → Status "" and `ErrorBadge` hidden. Then set the client attribute back to T. Screenshot.
- T4 stays BLOCKED until PC-14; not part of this re-run.

Acceptance unchanged; `git diff --stat src/server` stays empty.

## Amendment 2 (2026-12-01, re-run visual FAIL)
Re-run: smoke 13/13, T2 "Walk to the bay", T3 close/reopen PASS; probe 0. **FAIL:** the badge covers the start of the text ("s door opens…").
**Cause:** `UIPadding` pads the label's **children** too, so `ErrorBadge` at `UDim2.fromScale(0, 0.5)` moves 26 px right, onto the text. Every caller hits this, the toast as well (badges at offset 8 + padding 44 = x 52). All status labels are Left-aligned (`UiKit.label`, `listStatus`). Fix: place the badge at a negative offset, inside the padding.

### Fix steps (client + shared, no server change, tier M)
1. `src/shared/UiStyle.lua`: add
   `function UiStyle.badgeSlot(basePad: number, size: number, gap: number): { padLeft: number, x: number }` → `{ padLeft = basePad + size + gap, x = -(size + gap) }` (x relative to the padded edge; badge left edge = `basePad`). Constants `UiStyle.StatusBadge = table.freeze({ size = 20, gap = 6 })`, `UiStyle.ToastBadge = table.freeze({ size = 28, gap = 8 })`.
2. `UiKit.setStatusError`: replace the hard-coded 20/26 with `UiStyle.StatusBadge` and `badgeSlot(base, …)`; set `badge.Position = UDim2.new(0, slot.x, 0.5, 0)` on **every** call, padding `UDim.new(scale, if isError then slot.padLeft else base)`. Comment: the badge sits inside the left padding.
3. `WorldLabels.client.lua` (require `UiStyle`) toast: `slot = UiStyle.badgeSlot(8, 28, 8)` (padLeft 44, x −36); `toastBadge` and `toastErrorBadge` get `Position = UDim2.fromOffset(slot.x, 8)`; `toastPadding.PaddingLeft = UDim.new(0, slot.padLeft)`.
4. Centered/right-aligned labels need no extra code: text never renders left of the padded box, the badge always does.

### Tests (headless, `tests/studio/Cases/UiStyle_Test.lua`)
- `badgeSlot(0, 20, 6)` → padLeft 26, x −26; `badgeSlot(8, 28, 8)` → padLeft 44, x −36.
- Invariant for basePad in {0, 4, 12} and both constants: the badge's left edge `padLeft + x == basePad`; its right edge `padLeft + x + size == padLeft - gap` (< text start).

### Re-run (smoke + these steps)
- **T3 visual, each caller**, with a layout assertion in the client context: `badge.AbsolutePosition.X + badge.AbsoluteSize.X <= label.AbsolutePosition.X + pad.PaddingLeft.Offset` and the badge's left edge `>= label.AbsolutePosition.X`; screenshot, first letter visible:
  - Advent: client `AdventToday` = T+1, press Door_(T+1) → "This door opens on December T+1."
  - Toast: `Remotes.Notify` `wrongCar` {3, 3} → "Tree #3 goes to car #3".
  - Quest, Event shop and Shop status: any reachable server error (repeat claim, or `shopErrorBusy` by spamming), else BLOCKED with reason; StockingMode reason: carry a tree and press stock on a full or invalid slot (`handsFull` or `errorText`).
- **T2 no-trees half (clean state):** empty every bay (stock all bay trees onto the lot), then `tutorialSet {step = "Stock"}`, place an order; while the truck drives, HintBar "Trees are on the way" and `TutorialWorldArrow` on the arriving bay. Bays not emptiable: BLOCKED (not FAIL), evidence `stepHint` (~322).
- T4 stays BLOCKED (PC-14).
