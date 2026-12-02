# CM2-ONB5 — Return hooks

Rule: all decided; anything missing → stop and report.
**Order:** after NET1 and ONB4 are on `main` (reads ONB4's summary `goal`). Not green by the freeze → `wip/CM2-ONB5`.

## Goal
Returning saves open with "Welcome back!" (what waits); Saves or the Roblox menu shows "Come back tomorrow!"; a save's first sale offers the notification opt-in.

## Source of truth
Backlog CM2-ONB5 (`docs/BACKLOG_LATER.md`, ideas 9-11); DECISION_LOG 2026-11-29 "first-session onboarding overhaul" B (9)-(11) + rulings (10), (11); PRODUCT_SPEC "no offline progress". Planner rulings:
- (R1) Client-only, read-only: Advent/daily from the existing `Advent*`/`Daily*` player attributes, quests/stock/goal from one `Company.GetSummary`. No action, save field or bump (29 stays free).
- (R2) Returning save = `TutorialStep` attribute `"Done"`/`"Skipped"`. Each card at most once per server session.
- (R3) No pre-leave client hook exists: triggers are the Saves rail button and `GuiService.MenuOpened`.
- (R4) Opt-in on `FirstSaleAt` (once per save, ONB3B), once per session; Roblox's prompt rules respect declines; no persisted flag.
- (R5) Sending needs an owner notification string + Open Cloud key: PC entry.

## Implementer tier
Tier: M. Reason: client feature across several scripts (welcome flow, modal gating, Roblox API), no saves, money or remotes.

## Skill checks
- gui: panel as `QuestPanel` with `UiTheme.Dialogs.Quests`, no new UiTheme box; probe 0 at 1920x1080 and 844x390; ui_scan 0 (no literal `Color3`/font/`TextSize`).
- gui/input: `UiKit.claimModal("ReturnPanel", hide)`, release on every hide; `UiKit.button` + `onActivated`, rows 44 px.
- localization: keys en + de, ≤ 6 words, numbers via `localizedFormat`.
- security/game-design: no remote, cash or save change; no pressure wording.
- luau: `--!strict`; `ReturnHooks` pure; `ExperienceNotificationService` calls in `pcall`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/{ReturnHooks (New), GameConfig, Localization}.lua` | New/Change | steps 2, 1 (after `GameConfig.Goals`), 3 |
| `src/client/ReturnPanel.lua` | New | step 4 (ModuleScript) |
| `src/client/ReturnHooks.client.lua` | New | step 5 |
| `src/client/SavePicker.client.lua` | Change | step 6 |
| `src/client/UiKit.lua` | Change | step 7 |
| `tests/headless/run.luau` | Change | `ReturnHooks = "src/shared/ReturnHooks.lua"` in `sourcePaths` |
| `tests/studio/Cases/ReturnHooks_Test.lua` | New | tests |
| `docs/{GAME_DESIGN,TEST_PLAN,DECISION_LOG}.md` | Change | one line each |

## Data and config
`GameConfig.ReturnHooks = { WelcomeDelaySeconds = 2, WelcomeWaitSeconds = 20, NotifyDelaySeconds = 4 }` (all PROVISIONAL). No save fields.
`export type Line = { id: string, key: string, args: { any }, innerKey: string?, innerArgs: { any }?, rail: string? }`.

## Steps
1. **GameConfig**: block above.
2. **`ReturnHooks.lua`**: local `isCount(v)` = finite non-negative integer. `export type Input = { adventPhase, adventToday, adventClaimable, dailyClaimable, dailyNext, dailyGroup, summary: any }`. Bad types read as absent, never error.
   - `isReturning(step: any): boolean`.
   - `welcomeLines(input): { Line }`, this order, each only if its rule holds:
     | id | rule → key {args} | rail |
     |---|---|---|
     | Advent | phase `"Open"`, claimable ≥ 1 → `returnAdvent` {n} | `AdventButton` |
     | Daily | `dailyClaimable == true` → `returnDaily` {} | `QuestsButton` |
     | Quests | `summary.quests.claimable` ≥ 1 → `returnQuestsReady` {n}; else rows not claimed/complete/locked ≥ 1 → `returnQuestsOpen` {count} | `QuestsButton` |
     | Stock | sum of `isCount` values of `summary.stock` > 0 → `returnStock` {sum}; else `returnStockEmpty` {} | nil |
     | Goal | `summary.goal.textKey` string → `returnGoal`; complete → innerKey `hudGoalCollect` {`UiTheme.formatMoney(rewardCash)`}; `SellTrees` → innerKey `textKey` {target}; else `textKey` {} | nil |
   - `sessionLines(input)`: Advent: the Advent line above if it holds; else phase `"Open"`, today 1..23 → `sessionAdventNext` {today+1}, rail `AdventButton`. Daily: `returnDaily` if claimable; else `dailyNext` integer in `1..#GameConfig.DailyRewards.Days` → `r = DailyRewards.rewardFor(next, dailyGroup == "Active")`: `r.cash > 0` → `sessionDailyCash` {next, formatMoney(r.cash)}, else `sessionDailyRep` {next, r.reputation}; rail `QuestsButton`.
   - `KEYS: { string }` = all step-3 keys.
3. **Localization** (en / de): `returnWelcomeTitle` "Welcome back!" / "Willkommen zurück!"; `returnAdvent` "%d Advent doors to open" / "%d Adventstürchen offen"; `returnDaily` "Daily gift is ready" / "Tagesgeschenk ist bereit"; `returnQuestsReady` "%d quests to collect" / "%d Aufgaben abholen"; `returnQuestsOpen` "%d quests to do" / "%d Aufgaben offen"; `returnStock` "%d trees in stock" / "%d Bäume auf Lager"; `returnStockEmpty` "Bays empty: order trees" / "Buchten leer: Bäume bestellen"; `returnGoal` "Next goal: %s" / "Nächstes Ziel: %s"; `returnGo` "Let's go!" / "Los geht's!"; `sessionTitle` "Come back tomorrow!" / "Komm morgen wieder!"; `sessionAdventNext` "Door %d opens tomorrow" / "Türchen %d öffnet morgen"; `sessionDailyCash` "Day %d gift: $%s" / "Tag %d Geschenk: $%s"; `sessionDailyRep` "Day %d gift: ★ %d" / "Tag %d Geschenk: ★ %d"; `sessionOpenSaves` "Open saves" / "Spielstände öffnen"; `sessionStay` "Keep playing" / "Weiterspielen"; `sessionOk` "OK" / "OK".
4. **`ReturnPanel.lua`**: `gui = UiKit.screenGui("ReturnUI", 15)`, built as `QuestPanel`. Row with `rail` → `UiKit.button` (Cream): hide, `UiKit.pressRail(rail)`; else `UiKit.label`. Text: `innerKey` → `localizedFormat(key, localizedFormat(innerKey, table.unpack(innerArgs)))`, else `localizedFormat(key, table.unpack(args))`.
   - `ReturnPanel.gui`; `ReturnPanel.state = { welcomeShown = false, sessionShown = false }`.
   - `show(kind: "Welcome" | "Session", lines, onContinue: (() -> ())?)`: Welcome → `returnWelcomeTitle`, `Go` (Gold). Session → `sessionTitle`; `OpenSaves` (Gold; hide, `onContinue()`) + `Stay` (Cream) if `onContinue`, else `Ok` (Gold). Claims the modal.
   - `hide()`; `openKind(): string?`; `input(summary)` reads the six attributes.
   - `offerSession(onContinue)`: shown already, not ready, not returning, or empty `sessionLines` → `onContinue` if given, return; menu call (nil) also needs a free screen. Else `sessionShown = true`, `show("Session", …)`.
5. **`ReturnHooks.client.lua`**:
   - Welcome: on `CompanyReady` → true or `ActiveSaveId` change while ready, if not `welcomeShown` and returning: wait `WelcomeDelaySeconds`, poll 0.5 s for a free screen (no held modal, base layer or computer) up to `WelcomeWaitSeconds` (timeout → give up); `UiKit.request(BusinessAction, "Company.GetSummary", {})` (not ok → give up); `welcomeShown = true`; `show("Welcome", welcomeLines(input(data)))`. A token cancels on save switch.
   - `GuiService.MenuOpened` → `ReturnPanel.offerSession(nil)`.
   - Opt-in (R4): `FirstSaleAt` change, once per session, after `NotifyDelaySeconds`: `pcall` `GetService` + `CanPromptOptInAsync` (error `Failed`, not `true` `NotEligible`), `pcall(PromptOptIn)` → `Prompted`/`Failed`; `OptInPromptClosed` → `Closed`; attribute `NotifyState` on `ReturnPanel.gui`.
   - Studio action `"returnhooks"`: `welcome` (fetch, show; ignores flags/tutorial), `session` (no `onContinue`) → `{ ok, visible, kind, lines = "<ids,>" }`; `state` → `{ ok, welcomeShown, sessionShown, notifyState, open = openKind() or "" }`; `close`; else `UnknownArg`.
6. **SavePicker**: require `ReturnPanel`; `UiKit.onActivated(savesButton, open)` → `UiKit.onActivated(savesButton, function() ReturnPanel.offerSession(open) end)`.
7. **UiKit `studioHook`**: prepend `studioActions[action] ~= nil or ` to the `openmanager … firstsale` branch condition (keeps names ONB4 added).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| ReturnHooks_Test | returning rule | Done, Skipped true; Stock, Order, nil, 1 false |
| ReturnHooks_Test | welcome lists all five in order | ids, args, rails per table |
| ReturnHooks_Test | welcome skips what is not waiting | nothing waiting → only `returnStockEmpty` |
| ReturnHooks_Test | quest line ready vs open | claimable 2 → Ready {2}; 0 with 1 open of 4 → Open {1}; all claimed → none |
| ReturnHooks_Test | goal line | complete → `hudGoalCollect` {formatMoney(150)}; SellTrees 3 → {3}; ParkingTier → {} |
| ReturnHooks_Test | session advent | claimable 1 → `returnAdvent`; today 5 → {6}; today 24 → none; Before → none |
| ReturnHooks_Test | session daily | claimable → Daily; next 2 → {2, formatMoney(500)}; 3 → Rep {3, 150}; Active → 1000; 0, 8, 1.5, "2" → none |
| ReturnHooks_Test | bad input never errors | NaN, strings, `summary = 5` → only StockEmpty / {} |
| ReturnHooks_Test | keys exist and are short | every `KEYS` in en and de, ≤ 6 words, same `%` count |
| ReturnHooks_Test | config sane | 3 values positive |

## Playtest (Studio, via playtester)
Not Studio-now (client UI only): queue "Studio-Test ausstehend". No runner step; client via `StudioUiHook`.
1. Smoke run PASS; active save with `TutorialStep` Done (else `Tutorial.Skip`).
2. Server: `player:SetAttribute("FirstSaleAt", os.time())` → within 10 s `returnhooks state` `notifyState` ∈ {Prompted, NotEligible, Failed}; no Output error.
3. `returnhooks welcome` → visible, `lines` contains `Stock` and `Goal`; probe 0 at 1920x1080 and 844x390; `press` `Go` → `open` "".
4. `press` `SavesButton` → `open` "Session", probe 0 (both sizes); `OpenSaves` → picker; close; `SavesButton` → picker directly.
5. Rejoin → within 25 s `welcomeShown` true, card shown.

## Acceptance
- `lune run tools/check.luau` green, tests = count after ONB4 **+10 passed / +10 run**; `ui_scan` 0 hits.
- Backlog (a)-(c) as steps 4-6 (day-2 preview = tomorrow's gift on day 1); (d) playtest 1-5 PASS (batched); `SCHEMA_VERSION` unchanged; no new action.

## Out of scope
Sending notifications (R5); a persisted decline flag; funnel events; UiController/QuestPanel/HUD changes.
