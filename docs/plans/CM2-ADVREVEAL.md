# CM2-ADVREVEAL — Advent door reveal for small kids

Written by: `planner` (Opus 5.5). Rule: all decided; anything missing: stop and report.
Rework of the done 2026-12-03 reveal (its plan: git `bb50821`).

## Goal
A 5-year-old sees at a glance what an Advent door gave: one big picture, one short big word, a light burst; the calendar's footer shows the same as a big icon-plus-word row. No minutes, no small print.

## Source of truth
DECISION_LOG 2026-12-04 "Advent reveal and Analytics chart look bad …" item 2 and "Rules" (client flag fallback; RC10 must-have). Backlog entry CM2-ADVREVEAL (open, M). Screenshot `docs/art/owner-feedback/2026-12-04/advent-reveal.webp`.

## Implementer tier
Tier: M. Reason: client-only animation and a reward-kind mapping across `AdventReveal.lua`, `AdventPanel.lua` and `UiTheme.lua`; no save, money or remote change.

## Skill checks
- gui: phone first; the card fits `m.width/m.height - 2*m.margin` (existing `applyLayout` clamp); check compact 844x390 and desktop 1564x730.
- gui: the reveal card stays a tap-to-close `hitArea`; FX pieces are `Active = false`, `Interactable = false` (never steal taps).
- gui: per-screen cleanup: `close()` destroys every FX piece and cancels tweens; repeat open/close leaves 0 FX children.
- gui: every tween has a `task.delay` guard writing the end state (existing pattern in `AdventReveal.lua`).
- localization: player text only via `Localization.lua` keys, EN and DE both; no literal strings in client code (the "x2" badge too).
- luau: `--!strict`, typed `AdventKidView`; the pure mapping lives in `UiTheme`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `AdventReveal` kid keys + flag; `adventKidView`, `adventKidWord` |
| `src/shared/Localization.lua` | Change | 6 keys EN and DE |
| `src/client/AdventReveal.lua` | Change | kid reveal path, FX, x2 badge, `fillPicture`, hook `advreveal <n>` |
| `src/client/AdventPanel.lua` | Change | footer `RewardRow`, hook `adventrow <n>` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 2 tests |

## Data and config
Add to `UiTheme.AdventReveal` (all PROVISIONAL; old keys stay for the fallback):
`kidStyle = true` (the client flag: `false` = today's reveal card and today's footer status text, unchanged code paths), `kidWidth = 340`, `kidHeight = 320`, `kidCompactWidth = 270`, `kidCompactHeight = 240`, `kidSymbolSize = 150`, `kidCompactSymbolSize = 104`, `kidShineSize = 240`, `kidCompactShineSize = 170`, `kidWordTextSize = 44`, `kidCompactWordTextSize = 32`, `kidBadgeTextSize = 34`, `kidCompactBadgeTextSize = 26`, `kidChipSize = 44`, `kidChipTextSize = 22`, `kidPopFrom = 0.5`, `kidPopSeconds = 0.4`, `kidRollSeconds = 0.8`, `kidThumpScale = 1.25`, `kidThumpSeconds = 0.2`, `kidSparkles = 10`, `kidSparkleSize = { 10, 16 }`, `kidSparkleSpread = { 80, 150 }`, `kidSparkleSeconds = 0.9`, `kidConfetti = 14`, `kidConfettiSize = { 6, 12 }`, `kidConfettiSeconds = 1.2`, `kidRowIconSize = 44`, `kidRowTextSize = 26`.
Confetti and sparkle colours: `UiTheme.FirstSaleBurst.confettiColorNames`. Hold and extras: existing `holdSeconds`, `extrasSeconds`.

Localization (EN / DE):
| Key | EN | DE |
|---|---|---|
| `adventKidCash` | `+$%s!` | `+%s $!` |
| `adventKidRep` | `+%d ★!` | `+%d ★!` |
| `adventKidBoost` | `x2 CASH!` | `x2 GELD!` |
| `adventKidDecor` | `NEW DECOR!` | `NEUE DEKO!` |
| `adventKidSpecial` | `MEGA GIFT!` | `MEGA-GESCHENK!` |
| `adventKidX2` | `x2` | `x2` |
Chips reuse `adventRevealCash` / `adventRevealRep`.

## Steps
1. **UiTheme** (after `adventRevealItems`):
   - `export type AdventKidView = { kind: string, picture: string, wordKey: string, amount: number?, decorId: string?, chips: { { kind: string, amount: number?, id: string? } } }`
   - `UiTheme.adventKidView(items): AdventKidView?` — `nil` for 0 items. Has a decor item and at least one cash/reputation item → kind `special`, picture `decor`, `decorId`, word `adventKidSpecial`, chips = the cash/reputation items in order. Decor only → `decor`, picture `decor`, word `adventKidDecor`, chips `{}`. Else main = `items[1]`: cash → picture `art_reveal_cash`, word `adventKidCash`, amount; reputation → `art_reveal_reputation`, `adventKidRep`, amount; boost → `art_pass_cash_x2`, `adventKidBoost`, amount = nil; chips = `items[2..]`.
   - `UiTheme.adventKidWord(view, value: number): (string, { any })` → cash: `(key, { UiTheme.formatMoney(value) })`, reputation: `(key, { value })`, others: `(key, {})`.
2. **AdventReveal** (keep the legacy path bit-for-bit; branch at the top of `show`: `if not CONFIG.kidStyle then <today's body> end`):
   - `applyLayout`: when `kidStyle`, use the `kid*` sizes (card, symbol, shine, word text, chip size); the word label (`amount`) sits under the symbol as today; the Limited `tag` under the word.
   - `build`: add `Badge` (TextLabel, text `localized("adventKidX2")`, Heading font, `UiKit.Colors.Cream` on `UiKit.Colors.Red`, `UICorner` 10, `UIPadding` 6, AutomaticSize X, AnchorPoint (1,1) at the symbol's bottom-right, ZIndex 5, hidden); `WordPop` UIScale on `amount`; `Fx` Frame (full card, transparent, ZIndex 4, `ClipsDescendants = false`).
   - `AdventReveal.fillPicture(parent: GuiObject, view: AdventKidView)` (public): picture `decor` → `DecorPicture.fill(parent, decorId)`, else the `UiSkins.content(picture)` ImageLabel; fallbacks in order `art_icon_cash` (boost and cash), `art_icon_reputation`, `art_icon_decor_shop`, then `UiKit.setIcon` with the existing `FALLBACK_ICON` (boost → `cash`, not `clock`).
   - `showKid(view)`: pop `kidPopFrom → 1` over `kidPopSeconds` (Back, Out) = the bounce; shine rotates as today; `Badge.Visible = view.kind == "boost"`; tag visible for `decor` when `isLimitedDecor`, and for `special` when its decor is Limited. Cash/reputation: the word counts up from 0 over `kidRollSeconds` via `adventKidWord` + `rolledValue`; other kinds show the final word at once. At roll end (or at pop end without roll): `WordPop` `kidThumpScale → 1` over `kidThumpSeconds` (Back, Out), sound `Effects.play("Cash")` for cash/special/boost, else `"Notice"`. At show: `kidSparkles` diamonds (Frame, Rotation 45, size from `kidSparkleSize`) fly from the symbol centre outward to a random radius in `kidSparkleSpread` and fade to Transparency 1 over `kidSparkleSeconds` (Quad, Out); `kidConfetti` pieces fall from the card top to its bottom over `kidConfettiSeconds` (Linear, Rotation ±360). Each piece is destroyed on `Completed`; one guard `task.delay(max seconds + GUARD_SECONDS)` clears `Fx`. Chips after `kidPopSeconds + roll`: `kidChipSize` picture + `adventRevealCash`/`Rep` text at `kidChipTextSize`. Auto-close after `kidPopSeconds + roll + extrasSeconds + holdSeconds`; tap closes.
   - `close()`: also clears `Fx`, hides `Badge`, resets `WordPop.Scale = 1`.
   - `state()` adds `kind` (string, `""` when none), `badge` (bool), `fx` (live `Fx` children), `kidStyle` (bool); `text` stays the word.
   - Hook `advreveal`: a numeric arg `"1"`..`"24"` shows door n's `AdventCalendar.rewardFor(n)` as response data (fields `cash`, `reputation`, `boostSeconds`, `decor`); old args unchanged.
3. **AdventPanel**: in the footer add `RewardRow` (Frame, full footer size minus the compact Close width as `status`, hidden; horizontal `UIListLayout`, vertical centre, padding 8): `Picture` Frame `kidRowIconSize` square + `Word` label at `kidRowTextSize`, Heading font, AutomaticSize X. `local function showRow(door: number, data: any)`: view = `adventKidView(adventRevealItems(data))`; if nil and `AdventCalendar.rewardFor(door).boostSeconds > 0` → view from `{ { kind = "boost" } }` (Cash Rush maxed reads "x2 CASH!"); fill with `AdventReveal.fillPicture`, word via `adventKidWord(view, view.amount or 0)` (special: `adventKidSpecial`). In `openDoor` success: kidStyle → `status.Text = ""`, `showRow`; else today's `successText`. Errors and `open()` hide the row. Studio hook `adventrow <n>`: opens the panel, runs `showRow(n, rewardFor(n) as data)`, returns `{ ok = true, visible, word, picture }` (picture = the art key used or `decor`/`icon`).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `UiTheme_Test.lua` | `Advent kid view for all 24 doors (CM2-ADVREVEAL)` | for n = 1..24 with `rewardFor(n)` as data: view not nil; kind in {cash, reputation, boost, decor, special}; picture and wordKey non-empty; `Localization.format("en", key, args…)` non-empty, lower-cased has no `min`, length ≤ 16; doors 4, 10, 15, 21 → `boost` with `x2 CASH!`; 6, 13, 20, 24 → `special` with 2 chips; 5 → `decor`; 1 → `+$500!`; 2 → `+100 ★!` |
| `UiTheme_Test.lua` | `Advent kid config (CM2-ADVREVEAL)` | `kidStyle == true`; `kidPopSeconds + kidRollSeconds + kidThumpSeconds <= 1.5`; `kidConfettiSeconds <= 1.5`; `kidSparkleSeconds <= 1.5`; kid close total `<= 5`; `kidCompactHeight <= 390 - 2*24`; all 6 keys exist in EN and DE |

## Playtest (Studio, via playtester)
Desktop 1564x730, smoke run first.
1. `advreveal 1`: `kind = cash`, word counts up, ends `+$500!`, `fx > 0` at once, `fx = 0` and `rolling = false` after 1.5 s; no text with `min`.
2. `advreveal 4`: `kind = boost`, `badge = true`, word `x2 CASH!`, picture coins with arrow (no hourglass).
3. `advreveal 5` (decor, Limited tag) and `advreveal 6` (special, `MEGA GIFT!`, extras 2); `advreveal 2` (`+100 ★!`).
4. Tap the card → `visible = false`, `fx = 0`. Repeat step 1 three times quickly: no leftover FX.
5. `adventrow 4` → `visible = true`, word `x2 CASH!`; `adventrow 1` → `+$500!`. Probe: row inside the footer, not under the Close.
6. Phone 844x390: in the CM2-RC10 phone check (8).

## Acceptance
- `lune run tools/check.luau` PASS: stylua, selene, tests = previous count + 2, rojo build; ui_scan 0.
- Client only: no server, remote, save or schema change (diff touches only the 5 files).
- Backlog (a)-(d) hold; `kidStyle = false` restores today's reveal and footer line exactly.

## Out of scope
Boost timer bar or ring (owner "if at all": none). New art uploads. Server reward values. The board doors and the Analytics chart (CM2-ANALYTICSBARS).
