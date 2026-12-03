# CM2-ADVREVEAL — Centre-screen reveal when an Advent door opens

Written by: `planner-high` (Opus 5.5) as part of the 2026-12-03 Advent batch; tier M. Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
When a door opens, a short pop-up in the middle of the screen shows what the player got: the cash symbol with the number counting up from 0 to the amount (or reputation / Cash Rush minutes / the decor picture), the other parts of the reward as small chips, and the red "Limited" tag on decor. Cool but not overdone: pop-in, a soft rotating shine, count-up, closes by itself after about 4 s or on tap.

## Source of truth
DECISION_LOG "2026-12-03 — owner: Advent reveal, Limited decor on Advent Sundays, missed doors lapse" (18:35 wish; 18:45 plugin, superseded; 19:00 "no plugin, built in code, cool but not overdone", binding). Count-up pattern: `FirstSaleBurst.roll` and `UiTheme.rolledValue` (CM2-ONB3B). End-state guards: GOALPOP Amendment b, SHOPSCROLL A2.

## Implementer tier
Tier: M. Reason: new client module with timers and a small state machine; no server, save, money or remote change (amounts only displayed from the server's response).

## Skill checks
- roblox-gui: centred card inside the safe area; fits 666x374 (compact) and 1564x730; no full-screen dim, no input blocking outside the card.
- roblox-gui: the end state never depends on a tween: every tween has a `task.delay` guard that writes the final value (Studio windows may not render, frozen tweens seen 2026-12-03).
- roblox-gui: per-show cleanup (connections, viewport clone) on close; showing again replaces, never stacks.
- roblox-localization: text only through `Localization` keys (en + de); labels ≤ 3 words.
- roblox-security: display only; the amounts come from `response.data` of `Advent.Open`; nothing is sent.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/client/AdventReveal.lua` | New | the reveal card, `show`, `close`, `state` |
| `src/shared/UiTheme.lua` | Change | `UiTheme.AdventReveal` config; pure `UiTheme.adventRevealItems(data)` |
| `src/client/AdventPanel.lua` | Change | call `AdventReveal.show(response.data)` on a successful open |
| `src/shared/Localization.lua` | Change | 3 keys (en + de) |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | one new test |
Do not touch `UiController.client.lua` or `ShopPanel.client.lua`.

## Data and config
`UiTheme.AdventReveal` (all PROVISIONAL, CM2-ADVREVEAL):
`{ displayOrder = 40, width = 320, height = 300, compactWidth = 260, compactHeight = 230, symbolSize = 112, compactSymbolSize = 80, shineSize = 190, compactShineSize = 140, amountTextSize = 40, compactAmountTextSize = 30, chipSize = 40, popFrom = 0.6, popSeconds = 0.25, rollSeconds = 1.2, extrasSeconds = 0.2, holdSeconds = 2.2, shineRgb = { 255, 214, 110 }, shineTurnSeconds = 4 }`
Localization (en / de): `adventRevealCash` `$%s` / `%s $`; `adventRevealRep` `+%d ★` / `+%d ★`; `adventRevealBoost` `+%d min` / `+%d Min`. Decor names use `decorName<id>`; the tag uses `decorLimited` (from CM2-ADVRULES).

## Steps
1. `UiTheme.adventRevealItems(data: any): { { kind: string, amount: number?, id: string? } }`. A value counts when it is a finite number > 0 (`x == x`, `< math.huge`), floored. Order: `cash` (amount), `reputation` (amount), `boost` (amount = `math.ceil(boostSeconds / 60)`), `decor` (id, only when a non-empty string). Non-table → `{}`. Item 1 is the main item; the rest are extras.
2. `AdventReveal.lua` (module, `--!strict`). State: `gui` (lazy, `UiKit.screenGui("AdventRevealUI", CONFIG.displayOrder)`), `card`, `token: number`, `rollConnection`, `shineTween`.
   - Build once: `card` = `TextButton` "RevealCard", `Text = ""`, `AnchorPoint (0.5, 0.5)`, `Position fromScale(0.5, 0.5)`, `UiKit.card(card)`, `Visible = false`, a `UIScale` "Pop". Children: `Shine` (Frame, circle via `UICorner` scale 1, `BackgroundColor3` from `shineRgb`, `UIGradient` Transparency `NumberSequence.new(0.2, 1)`, centred behind the symbol), `Symbol` (Frame, square, centred in the top half; holds an `ImageLabel` "Art" or the decor picture), `Amount` (`UiKit.label`, bold, centred under the symbol), `Tag` (red pill like CM2-ADVRULES step 6, text `decorLimited`, under `Amount`, hidden by default), `Extras` (Frame with `UIListLayout` horizontal, centred, bottom of the card; hidden until step d).
   - Sizes from `UiKit.onLayout(gui, m)`: `m.compact` picks the compact values.
   - `UiKit.onActivated(card, close)`.
3. `AdventReveal.show(data: any)`: `items = UiTheme.adventRevealItems(data)`; if `#items == 0` return. `close()` first, then `token += 1`, `local my = token`.
   a. Main symbol: `cash` → `UiSkins.content("art_icon_cash")`; `reputation` → `"art_icon_reputation"`; `boost` → `"art_boost_cash"`; `decor` → `DecorPicture.fill(symbol, id)` (on false, `art_icon_decor_shop`). If a piece has no content, fall back to `UiKit.setIcon` with `"cash"`, `"reputation"`, `"clock"` (boost), `"decor"` (existing `icon_*` names).
   b. Amount: `cash`/`reputation`/`boost` start at 0 with the item's key (`adventRevealCash` with `UiTheme.formatMoney(0)`, …); `decor` shows `localized("decorName" .. id)` and `Tag.Visible = AdventCalendar.isLimitedDecor(id)`.
   c. Pop: `card.Visible = true`, `Pop.Scale = popFrom`, tween to 1 over `popSeconds` (Back, Out); guard `task.delay(popSeconds + 0.05, …)` sets `Pop.Scale = 1` if `token == my`. Shine: tween `UIGradient.Rotation` 0 → 360 over `shineTurnSeconds`, repeat −1 (decorative; cancelled on close).
   d. Count-up (numeric main only): `RenderStepped` writes `UiTheme.rolledValue(0, amount, elapsed / rollSeconds)` through the item's key; at `elapsed >= rollSeconds` it writes `amount`, disconnects and `Effects.play("Cash")` (cash only). Guard: `task.delay(rollSeconds + 0.05, …)` writes `amount` and disconnects if still connected and `token == my`. Decor main: no roll (roll time 0).
   e. Extras: at `popSeconds + roll time` (`task.delay`), if `token == my`: build one chip per extra (`chipSize` icon + label with the same key and the final amount; decor chip = `DecorPicture.fill` + `Tag` pill below when Limited), `Extras.Visible = true`.
   f. Close: `task.delay(popSeconds + roll time + extrasSeconds + holdSeconds, …)` calls `close()` if `token == my`. Door 6 total ≈ 3.85 s.
4. `AdventReveal.close()`: `token += 1`; disconnect `rollConnection`; cancel `shineTween`; `card.Visible = false`; destroy the children of `Symbol` and `Extras` except layouts; `Tag.Visible = false`; `Extras.Visible = false`; `Pop.Scale = 1`.
5. `AdventReveal.state(): { [string]: any }` → `{ visible = card.Visible, text = Amount.Text, tag = Tag.Visible, extras = <chip count>, scale = Pop.Scale, rolling = rollConnection ~= nil }`.
6. Studio hook: `UiKit.setStudioAction("advreveal", fn)`; arg `"state"` → `state()` with `ok = true`; `"demo"` → `show({ cash = 3000, reputation = 250, decor = "AdventStarLantern" })`; `"democash"` → `show({ cash = 500 })`; `"close"` → `close()`; each returns `state()` with `ok = true`. Register at module load (client).
7. `AdventPanel.openDoor`: after a successful response (status line set as today), `AdventReveal.show(response.data)`. The panel stays open behind the card; the card's display order 40 is above `AdventUI` 15.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test | "Advent reveal items (CM2-ADVREVEAL)" | `{cash=500}` → 1 item cash 500; `{cash=3000, reputation=250, boostSeconds=0, decor="AdventStarLantern"}` → kinds cash, reputation, decor; `{decor="AdventWreath"}` → 1 decor item; `{boostSeconds=900}` → boost 15; `{boostSeconds=61}` → boost 2; `{cash=0, reputation=0, boostSeconds=0}` → empty; `{cash=0/0, reputation=-5, decor=""}` → empty; `nil` → empty; `popSeconds + rollSeconds + extrasSeconds + holdSeconds <= 5` |
Expected count: previous run's count + 1.

## Playtest (Studio, via playtester)
Precondition: Studio window restored; record the client viewport; if it is 1x1, judge by `state()` only.
1. `advreveal democash`: at once `visible` true; after 0.6 s `rolling` true or the text between `$0` and `$500`; after 1.6 s `text` `$500`, `rolling` false, `scale` 1; after 4 s `visible` false.
2. `advreveal demo`: after 1.7 s `text` `$3,000` (formatMoney), `extras` 2; the decor chip shows the "Limited" pill; after 4.2 s `visible` false.
3. `advreveal demo`, then a tap on `RevealCard` (UiKit `press`) → `visible` false at once; `advreveal demo` twice in a row → one card, `extras` 2 after 1.7 s.
4. Real door: `adventNow` Dec 6 noon with door 6 unopened (step 71 helpers), open the Advent panel, press door 6 → reveal shows `$3,000`, 2 extras, closes by itself; the status line still shows the old text; `probe ""` 0.
5. Phone 666x374 (emulator if the playtester can, else in the CM2-RC10 phone check): card inside the screen, text not clipped.

## Acceptance
- Checks: `lune run tools/check.luau` PASS (previous + 1).
- Every successful `Advent.Open` shows the reveal with the server's amounts; nothing for a failed open.
- With frozen tweens the card still reaches `scale` 1, the exact amount, the extras and closes (state hook proves it).
- No full-screen overlay; taps outside the card reach the game; no change in `src/server`, `UiController.client.lua`, `ShopPanel.client.lua`.

## Out of scope
- Owner pictures for the reveal (Batch 8 in `docs/art/OWNER_ADVENT_DECOR_PROMPTS.md`, PC-35): a small follow-up swaps `art_icon_cash` etc. for `art_reveal_*` once uploaded.
- Sound other than the existing `Cash` effect; confetti or screen-wide effects (owner: not overdone).
