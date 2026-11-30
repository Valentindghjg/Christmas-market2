# CM2-KID1 — Start in two taps

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A first-time player plays after at most 2 taps: the server picks or creates the save, the player taps one glowing free lot (or gets the nearest after 8 s). A returning player resumes the last-played save with 0 taps. Saves, co-op and codes stay behind "Saves"; "Join friend" is a big button with a number pad.

## Source of truth
PRODUCT_SPEC top bullet "Kid-simple UI" rule 3; DECISION_LOG 2026-11-30 "kid-simple UI" (planner ruling: auto-resume the last-played save); backlog item 0f rules and CM2-KID1 Accept (a)–(d); CM2-ONB1 funnel order.

## Implementer tier
Tier: L. Reason: save creation in the profile transform, the join flow around session lock and plot claim, idempotency across rejoin and double taps.

## Skill checks
- data: each profile change is one `UpdateAsync` transform that re-checks state inside (it may run twice; reset results at its start); no write when nothing changes; a failed read never writes.
- server-data: idempotent by state: "no saves" is re-checked in the transform, so two servers or a rejoin create at most one save.
- security: no new remote action; the client still sends only `Save.Plots`/`Save.Play`/`Save.Join`, validated as today; `preferPlotId` is server-only.
- gui: mobile first; buttons ≥ `UiTheme.MinTouch`; inside `CoreUISafeInsets`; bottom-centre clear of thumbstick and jump; close destroys everything it built (open/close twice leaks nothing); a tap is not an authority boundary.
- input: billboard buttons use `Activated`; gamepad/keyboard-only players are covered by the auto-claim.
- localization: new text only via `Localization.lua` keys (en + de); label ≤ 3 words, hint ≤ 6, toast ≤ 5.

## Files
| File | New/Change |
|---|---|
| `src/server/Services/SaveSlotStart.lua` | New (merged part) |
| `src/server/Services/SaveSlotService.lua` | Change: add `SaveSlotStart` to the merge list |
| `src/server/Services/SaveSlotPicker.lua` | Change: `_play` `preferPlotId` |
| `src/server/main.server.lua` | Change: `startPlayer` |
| `src/server/Services/StudioTestService.lua` | Change: hooks |
| `src/shared/GameConfig.lua`, `src/shared/Localization.lua` | Change |
| `src/shared/LotChoice.lua` | New |
| `src/client/LotTap.lua`, `src/client/JoinPad.lua` | New |
| `src/client/SavePicker.client.lua` | Change |
| `tests/studio/Cases/StartFlow_Test.lua`, `tests/studio/Cases/LotChoice_Test.lua` | New |
| `tests/studio/Playtest/Steps/StartFlow.lua` | New (step 81) |
| `tests/studio/Playtest/RunPlaytest.lua` | Change: install `"StartFlow"` right after `"Funnel"` |
| `tests/studio/Playtest/Support/Base.lua` | Change: actor wait |
| `src/shared/ModalCoordinator.lua`, `tests/studio/Cases/ModalCoordinator_Test.lua` | Change (step 12) |
| `tests/headless/run.luau` | Change: module paths `SaveSlotStart`, `LotChoice` (accepted) |

## Data and config
- No schema or profile version change. A created save is `newEntry(self._newSaveId(userId), string.format(SAVES.DefaultNameFormat, nextSaveNumber), now, "Solo")`, exactly as `Save.Create` with an empty name. Planner ruling: the stored name is save data shown to others through the name filter, not UI text, so it stays in `GameConfig.Saves.DefaultNameFormat` (this is the ticket's "default name").
- "First time" = chosen entry `role == "Owner"` and `lastPlayedAt == 0`. A legacy save never played since migration also gets the lot tap (harmless).
- New `GameConfig.Start` after `GameConfig.Saves`: `AutoClaimSeconds = 8` (PROVISIONAL), `FallbackPickerSeconds = 20` (PROVISIONAL; client opens the picker if nothing started), `JoinPadDigits = 5` (OWNER DECIDED 5-digit codes).
- Player attribute `StartPickSaveId` (string?): server sets it when the player must tap a lot; cleared on activation.

## Steps
1. **SaveSlotStart.lua** (`--!strict`, same header style as SaveSlotPicker). Methods:
   - `_startEntry(profile): any?` — first of: `SaveProfile.find(profile, profile.lastSaveId)`; the Owner entry with the largest `lastPlayedAt > 0` (tie: lower index); the first Owner entry; `profile.saves[1]`; else nil.
   - `_ensureStartSave(userId): (any?, boolean, string?)` — `_updateProfile` transform: `storedProfile(stored)` (refuse on error); `#current.saves > 0` → `current, false`; else insert the new entry, `nextSaveNumber += 1`, `current, true`. Returns (profile, created, errorCode); `created` reset at transform start.
   - `_startChoice(userId): (any?, string?)` — `_openProfile`; `self._active[userId] ~= nil` → `nil, "AlreadyPlaying"`; `_startEntry`; nil → `_ensureStartSave` then `_startEntry` on its profile (still nil → `nil, "ProfileCorrupt"`). Returns `{ saveId, created, pick = entry.role == "Owner" and entry.lastPlayedAt == 0, preferPlotId = <entry.lastPlotId if string> }`.
   - `startChoice(userId)` — guard pattern of `openProfile`: `_closing` → `ServerShuttingDown`; `_busy` → `SaveActionBusy`; busy flag, `pcall`, `_runPendingKick`; a throw warns and returns `nil, "InternalError"`.
2. **SaveSlotPicker `_play`**: automatic branch `self._plots:claim(companyId, preferred or settings.preferPlotId)` (PlotService ignores unknown/taken ids). `_handle` never passes it.
3. **main.server.lua**:
   - `local function startPlayer(player: Player)` before `onPlayerAdded`: `startChoice`; return if not `isInGame`; no choice → `CompanyError = err` unless `"AlreadyPlaying"`; `funnel:mark(player, "SaveChosen")`; `pick` → set `StartPickSaveId`, return; else `saveSlots:play(userId, saveId, { preferPlotId = choice.preferPlotId })`; failure while in game and `activeCompanyId == nil` → `CompanyError = playError`.
   - `onPlayerAdded`: `return` at the end of the `noFreePlotJoin` block; then `startPlayer(player)` as the last line (replace the comment "Otherwise the save picker chooses…" with "CM2-KID1: otherwise the server starts the player").
   - Activation handler: `StartPickSaveId = nil` next to `PlotPickSaveId`.
   - Funnel: Joined (begin) → SaveChosen (startPlayer) → PlotChosen (activation) → AtLot (spawn); the `Save.Plots` mark stays.
   - StudioTestService install deps: `startPlayer = startPlayer`.
4. **StudioTestService** hooks: `commands.startPick({userId, saveId})` — real player (`NoPlayer`); entry in `openProfile(userId)` with role Owner and `lastPlayedAt == 0`, else `BadArgument`; sets `StartPickSaveId`. `commands.startPlayer({userId})` — real player; `saveSlots:leave(userId)` ok else `failure(code)`; `task.spawn(context.startPlayer, player)`.
5. **LotChoice.lua**: `LotChoice.nearest(plots: { { plotId: string, number: number, free: boolean } }, distanceOf: (plotId: string) -> number?): string?` — free plots with a distance; smallest wins; tie → lower `number`; none → nil.
6. **Localization** (en/de tables, next to `plotPicker*`): `lotTapHint` "Tap a glowing lot!" / "Tippe auf ein Leuchtfeld!"; `lotTapButton` "Here!" / "Hier!"; `lotTapTaken` "Taken! Try another!" / "Belegt! Nimm ein anderes!"; `joinFriendButton` "Join friend" / "Freund beitreten"; `joinPadTitle` "Friend's code" / "Code vom Freund"; `joinPadGo` "Go!" / "Los!"; `joinPadDelete` "⌫" / "⌫". Keep `joinCodePlaceholder`, `joinButton` (Localization_Test lists them).
7. **JoinPad.lua**: `UiKit.screenGui("JoinPadUI", 30)`; `UiKit.window` (dim), `UiKit.headerBand` (`joinPadTitle`, icon `team`), `UiKit.cornerClose`; display label "_ _ _ _ _" filled left to right; error label; `UIGridLayout` 3×4: `1`–`9`, `Delete`, `0`, `Go` (`PRIMARY`), cells ≥ `MinTouch * 1.25`. `Go` enabled only at `JoinPadDigits` digits. API: `open(onSubmit: (code: string) -> ())` (clears, `UiKit.claimModal("JoinPad", close)`), `close()` (`releaseModal`, fires `onClosed`), `isOpen()`, `showError(text)`, `onClosed: BindableEvent`.
8. **LotTap.lua**:
   - API: `open(saveId, choices, request, callbacks: { onFailed: (code: string) -> (), onJoinFriend: () -> () })`, `close()`, `isOpen()`, `pause(paused: boolean)` (unpause restarts at `AutoClaimSeconds`).
   - `UiKit.screenGui("LotTapUI", 19)`: top-centre card `lotTapHint` (icon `place`, left) + countdown label `math.ceil(remaining)`; bottom-centre `JoinFriend` button (`joinFriendButton`, icon `team`, 260 × `MinTouch * 1.5` px, `PRIMARY`) → `onJoinFriend`; toast label (`UiKit.animateToast`, 2 s).
   - Per free plot: `workspace.ChristmasMarketWorld.Plots[plotId].LotGround` (skip if missing) gets a `Highlight` `LotTapGlow` (`DepthMode = AlwaysOnTop`, `FillColor = Colors.Primary`, `FillTransparency = 0.45`, `OutlineColor = Colors.Cream`, `OutlineTransparency = 0`); a `BillboardGui` `"LotTap_" .. plotId` in PlayerGui (`Adornee = LotGround`, `AlwaysOnTop`, `Active`, `ResetOnSpawn = false`, `Size = UDim2.fromOffset(120, 120)`, `StudsOffsetWorldSpace = (0, 14, 0)`) with one round `TextButton` (`lotTapButton`, icon `place` top, `PRIMARY`) → `choose(plotId)`.
   - `choose(plotId)`: ignored while in flight; `Save.Play {saveId, plotId}`; `nil` → taps allowed again; ok → `close()`; `PlotTaken` → toast `lotTapTaken`, `Save.Plots`: `pick` → rebuild glows, restart countdown; no pick → `Save.Play {saveId}` (failure → `close()` + `onFailed`); other failure → `close()` + `onFailed(code)`.
   - Countdown 0 → `choose(LotChoice.nearest(choices.plots, distanceOf))`, distance from `HumanoidRootPart` (else camera position) to LotGround; nil → `Save.Play {saveId}`.
   - `close()` destroys glows and billboards, hides the banner, stops the countdown; idempotent; also runs when `ActiveSaveId` becomes non-nil.
9. **SavePicker.client.lua**:
   - Footer: `JoinCode` TextBox and `JoinSave` replaced by one `JoinFriend` button (`joinFriendButton`, icon `team`, `PRIMARY`, full width) → `openJoinPad()`.
   - `joinByCode(code)`: old `joinSave` body; success → `JoinPad.close()`, `LotTap.close()`, `play({ saveId })`; `SaveInUseElsewhere` → `JoinPad.close()`, `teleportTo({ code })`; else `JoinPad.showError(localized(Localization.saveErrorKey(code)))`.
   - `openJoinPad()`: `LotTap.pause(true)`; `JoinPad.open(joinByCode)`; `JoinPad.onClosed` → `LotTap.pause(false)` when `LotTap.isOpen()`.
   - `startPick(saveId)`: `Save.Plots`; `nil` → retry 3× 1 s apart, then `open()`; not ok → `open()` + `showError`; `pick` → `LotTap.open(saveId, data, request, { onFailed = open + showError, onJoinFriend = openJoinPad })`, `savesButton.Visible = true`; no pick → `Save.Play {saveId}`, failure → `open()` + `showError`.
   - Triggers: `StartPickSaveId` set → `startPick`; `playArrival` calls `startPick(saveId)` instead of `play` (keeps its wait loop, drops its `open()`).
   - `open()` calls `LotTap.close()` first; the `ActiveSaveId → nil` and `CompanyError` handlers return early while `LotTap.isOpen()`.
   - Script start: `CompanyError` → `open()` + error (as today); else `StartPickSaveId` → `startPick`; else `PlotPickSaveId` → `playArrival`; else `ActiveSaveId` → `savesButton.Visible = true`; else nothing. `task.delay(FallbackPickerSeconds)`: `ActiveSaveId == nil` and nothing open (picker, LotTap, PlotPicker) → `open()`.
   - Picker rows and the PlotPicker carousel behind "Saves" stay.
10. **Base.lua** actor wait: after `ProfileReady`, poll ≤ 30 s until `CompanyReady == true` or `StartPickSaveId`/`CompanyError` non-nil (`NOTE start flow not settled` on timeout).
11. **Steps/StartFlow.lua** `addStep("81", "START_FLOW", { "03" }, …)`, header documents it like `Steps/PlotPicker.lua` and says the client UI is checked by hand (plan "Playtest" M1–M4); server state only, no PlayerGui reads; `SAVE_K = "Playtest K"`:
    1. `before` = R's `ActiveSaveId`; hooks `funnelReset`, `startPlayer`; poll 20 s: `CompanyReady`, `ActiveSaveId == before`, `StartPickSaveId == nil`, `CompanyError == nil`; Onboarding log = 1 "Joined", 2 "Save chosen", 3 "Plot chosen", 4 "At own lot" (poll 5 s).
    2. `deleteLeftover(SAVE_K)`; create K; hook `startPick`; `StartPickSaveId == K` at once; poll `AutoClaimSeconds + 6` s (the client auto-claims): `ActiveSaveId == K`, `CompanyReady`, `PlotId ~= S.plotId`, `StartPickSaveId == nil`.
    3. `playSave(ctx.saveA)`, `deleteLeftover(SAVE_K)`; return `"resume 0 taps, funnel 1..4, auto-claim <PlotId>"`.
12. **ModalCoordinator.lua** (amendment 1): `OverBase = { Finder = true, JoinPad = true }`; comment: "JoinPad opens over the save picker; closing the pad returns to it (CM2-KID1)". `ModalCoordinator_Test` "OverBase holds only Finder" → renamed "OverBase holds Finder and JoinPad", adds `expect.equal(ModalCoordinator.OverBase.JoinPad, true)`, keeps the two `nil` checks.

## Tests (headless)
`StartFlow_Test` copies the fake-store `setup` of `SaveSlotService_Test.lua` (lines 5–152); test 3 builds a second service over the same stores.
| File | Test name | Asserts |
|---|---|---|
| StartFlow_Test | a new player starts on the starter save with a lot pick | starter id, pick, not created, 1 save |
| StartFlow_Test | a player without saves gets one Solo save, once | after deleting "Tree Lot 1": created, Solo, "Tree Lot 2", pick; repeat and close/reopen: same id, not created, 1 save stored |
| StartFlow_Test | two servers create only one save | B creates, A (closed) reuses: 1 save, same id |
| StartFlow_Test | a returning player resumes the last save on its last plot | played on Plot_02, left: same id, no pick, `preferPlotId` Plot_02; `play` lands on Plot_02 |
| StartFlow_Test | without lastSaveId the most recently played save wins | X at 1000, Y at 2000, Y deleted → X |
| StartFlow_Test | a taken preferred plot falls back to a free plot | Plot_02 held → Plot_01 |
| StartFlow_Test | startChoice is refused while a save is active | `AlreadyPlaying`, no write |
| StartFlow_Test | a double play of the start save loads once | same plotId, 1 activation |
| StartFlow_Test | an unreadable profile fails closed | `failCount = 99` → `ProfileUnavailable`, 0 writes |
| LotChoice_Test | picks the nearest free plot | nearer taken plot skipped |
| LotChoice_Test | breaks a tie by the lower number | |
| LotChoice_Test | returns nil when no plot is free | |
| LotChoice_Test | skips plots without a distance | |

## Playtest (Studio, via playtester)
Studio now. Smoke run + step `81 START_FLOW`, then manual. Server: `T = ServerStorage.StudioTestHook`, `U` = player UserId; fresh save X = `T:Invoke("saveAction", {userId=U, action="Save.Create", payload={name=X}}).data.saveId`, then `T:Invoke("startPick", {userId=U, saveId=X})`. Client data model: `G = LocalPlayer.PlayerGui`, `H = LocalPlayer.StudioUiHook`. Each M2–M4 call runs within the 8 s countdown (M4 pauses it).
- M1 Resume (0 taps): right after step 81 part 1, client: `G.SavePickerUI.Picker.Visible == false`, `G.LotTapUI:GetAttribute("Open") == false`. Then stop/start Play Solo: server `ActiveSaveId` = last save, `CompanyReady` within 20 s; client checks again; screenshot.
- M2 Lots glow, 1 tap: save "Playtest M"; ONE client call: wait ≤ 3 s for `LotTapUI` `Open == true`; `B` = `G` children named `LotTap_Plot_*`; `#B ≥ 1`, `#B` = number of `LotTapGlow` under `workspace.ChristmasMarketWorld.Plots`, = free plots in server `saveAction Save.Plots {saveId=M}` `data.plots`; then `H:Invoke("press", B[1].Name .. "/Here")` → `ok`. Within 2 s: server `ActiveSaveId == M`, `PlotId` = that plotId; client: no `LotTap_*`, no `LotTapGlow`, `Open == false`.
- M3 Screenshots: save "Playtest N", desktop capture of glowing lots, banner, "Join friend"; let it auto-claim; Device emulator landscape phone, save "Playtest P", capture again; `H:Invoke("probe", "LotTapUI")` → `problems` empty on both. Black viewport capture (TEST_PLAN 3b known limit) → BLOCKED with that note, probe results stand.
- M4 Join pad: save "Playtest Q"; press `LotTapUI/JoinFriend` → `JoinPadUI` `Open == true`; `Banner/Countdown` text unchanged after 3 s (paused); press `JoinPadUI/Panel/Keys/Key_1`..`Key_5` → attribute `Code == "12345"`; press `.../Go` → `Panel/Error` text non-empty; probe `JoinPadUI` empty; screenshot desktop + phone; press `JoinPadUI/Panel/CloseButton` → `Open == false`, LotTap auto-claims within `AutoClaimSeconds + 6` s (server `ActiveSaveId == Q`). Picker path: press `HudRailUI/Rail/SavesButton`, then the picker's `JoinFriend` (path from `G.SavePickerUI:FindFirstChild("JoinFriend", true)`) → pad open AND `Picker.Visible == true`; close pad → `Picker.Visible == true`, `JoinPadUI` Open false.
- Cleanup: server `Save.Play {saveId = <M1 save>}`, then `Save.Delete` M, N, P, Q (`confirmName` = name).
- Invite code with 2 real clients: Clients and Servers, Player1 Saves → Duo → code; Player2 pad → Go → on Player1's plot. No DataStore for test players → BLOCKED with the error.
- Teleport join, "server full": BLOCKED in Studio (TeleportService); covered by `CrossServer_Test`; owner checks live after RC8.

## Acceptance
- `lune run tools/check.luau` PASS; tests `950/950` (937 + 13).
- (a) No-save player: one Solo save server-side, never twice; free lots glow; one tap claims; no tap → nearest free lot after 8 s; claim via unchanged `Save.Play` validation and session lock.
- (b) Returning player resumes the last-played save on its last plot without a picker; list, rename, sizes, codes behind "Saves"; "Join friend" opens the pad.
- (c) Arrivals (`crossServerJoin`, `PlotPickSaveId`) precede the auto-start; teammate attach, `ServerFull`/`SaveTeleportError`, session lock unchanged; double taps ignored client-side, serialized server-side.
- (d) Funnel order 1..4 (step 81); M1–M4 PASS or precisely BLOCKED; desktop + phone screenshots.

## Amendment 1 (2026-11-30)
Step 81 runs on the server and cannot see PlayerGui: it checks server state only; client UI moves to manual M1–M4 (no new remote or test path). JoinPad over the picker: step 12 keeps the picker open behind the pad (closing the pad returns there).

## Amendment 2 (2026-11-30): phone layout
Fixed in KID1, not KID2 (the banner follows `hudLayout`, so a KID2 sign change carries over). Lots out of camera view: ONB2.
13. **UiTheme.lua** `UiTheme.lotTapBannerBox(m: Metrics, w: number, h: number, edge: number): Box`: `w = min(w, m.width - 2*m.margin)`; candidate `x = floor((m.width - w)/2)`, `y = edge`; `s = hudLayout(m, 0).sign`; if the candidate meets `s` grown by `edge` on each side: `x = max(m.margin + m.railWidth + edge, s.x + s.w - w)`, `y = s.y + s.h + edge`. Return box.
14. **LotTap.lua**: `UiKit.onLayout(gui, ...)` places `banner` at `lotTapBannerBox(m, BANNER_WIDTH, BANNER_HEIGHT, EDGE)` (AnchorPoint 0,0; offsets) and keeps it in a local `bannerBox`; `toastBox` uses `x = bannerBox.x + floor((bannerBox.w - TOAST_WIDTH)/2)`, `y = bannerBox.y + bannerBox.h + EDGE`.
15. **JoinPad.lua**: delete the `Fit` UIScale and `updateFit` (a second UIScale next to the window's `Open` does not apply). Add `applyLayout(m)` via `UiKit.onLayout(gui, applyLayout)` (also sets `KitCompact`); move `UiKit.cornerClose(closeButton)` after that call (phone keeps the bottom-left Cancel, no corner close over the header).
   - Desktop (`not m.compact`): today's values exactly (CELL, 3 columns, LayoutOrder 1..9, Delete 10, Key_0 11, Go 12; display h 56; error y 112 h 60; panel `PANEL_WIDTH` x `PANEL_HEIGHT`).
   - Phone: `c = math.clamp(floor((m.width - 2*m.margin - 3*PAD - LEFT_WIDTH - 5*GAP)/6), UiTheme.MinTouch, CELL)`; 6 columns (`FillDirectionMaxCells = 6`, CellSize c); LayoutOrder Key_1..Key_5 = 1..5, Delete 6, Key_6..Key_9 = 7..10, Key_0 11, Go 12; keys Size `(6c+5*GAP, 2c+GAP)`; display h 44; error y `HEADER+GAP+44+GAP` (100) h 32; panel `(3*PAD + LEFT_WIDTH + 6c + 5*GAP, 2*PAD + 184)`. At 666x316: c 55, panel 596x208, top 54.
16. **UiTheme_Test** (tests 952/952, was 950): "lot tap banner moves under the sign on a phone": `metrics(666,316)` → `{x=318,y=94,w=340,h=56}`; "lot tap banner stays centred on desktop": `metrics(1600,900)` → `{x=630,y=8,w=340,h=56}`.

**Playtest M5 (phone, simulator presets 666x374 and 667x317, landscape; desktop once).** One client call per check; `R(o)` = `{o.AbsolutePosition, o.AbsoluteSize}`, all in px; "inside" with 1 px tolerance.
- LotTap open: `R(G.LotTapUI.Banner)` and `R(.JoinFriend)` inside `R(G.LotTapUI)`; `R(Banner)` does not intersect `R(G.ChristmasMarketUI.Hud)` grown by 10 px nor any visible `TextButton` under `G.HudRailUI.Rail`. Desktop: Banner centred (|centreX - gui centreX| ≤ 1), Y offset 8.
- JoinPad open: every visible GuiObject in `G.JoinPadUI.Panel` (incl. Panel and Title's plaque) inside `R(G.JoinPadUI)`; top bar (corrected, see Amendment 3); `R(CloseButton)` does not intersect `R(Title)`; `Key_1.AbsoluteSize.X ≥ 44`; phone: `Keys` holds 6 columns (Key_6.AbsolutePosition.Y > Key_1's). Probes LotTapUI and JoinPadUI: 0 problems. Print numbers; screenshot each size.
- Acceptance adds: M5 PASS at both phone sizes; desktop M3/M4 unchanged.

## Amendment 3 (2026-11-30): top-bar check corrected
Ruling: the M5 check `JoinPadUI.AbsolutePosition.Y ≥ TopbarInset.Max.Y` was faulty; no product change. It compares two frames: `AbsolutePosition` is measured from the gui-inset origin (the line under the top bar), `TopbarInset` from the screen top. `UiKit.screenGui` sets `IgnoreGuiInset = false` + `ScreenInsets = CoreUISafeInsets`, so a gui that starts under the bar reads Y = 0. The project already relies on this: the probe's `topbarOf` treats `TopbarInset.Max.Y` as the "rise" of the bar *above* gui y = 0 (UiTheme `Topbar`, CM2-HUDSIGN, Studio-verified).

**Corrected check (replaces it; one client call per size, Play mode, JoinPad open):**
1. Create a temp `ScreenGui` `ScreenInsets = None`, `IgnoreGuiInset = true` in PlayerGui with a 1x1 `Frame` at `UDim2.fromOffset(0, 0)`; wait one frame; `o = Frame.AbsolutePosition.Y` (screen top in AbsolutePosition space); destroy it.
2. Print `o`, `GuiService:GetGuiInset()`, `TopbarInset.Max.Y` and, `screenTop = AbsolutePosition.Y - o` for `JoinPadUI`, `Panel`, `Title` (the plaque is `Title` skinned by `headerBand`) and `minTop` = the least screenTop over `Panel` and all its visible GuiObject descendants (covers plaque, snow cap, garland).
3. PASS when `o ≤ 0` and `JoinPadUI` screenTop and `minTop` are both `≥ TopbarInset.Max.Y - 1`. Expected: `o = -TopbarInset.Max.Y` (-58), JoinPadUI screenTop 58, `minTop` > 58; screenshot shows the plaque wholly below the top-bar buttons.

**Re-run:** only this check, at 666x374 and 667x317 (code unchanged since the M5 run; every other M5 check and desktop stand). No headless or smoke re-run.

## Amendment 4 (2026-11-30): "Saves" button after a resume
Blocker (review): the rail button starts hidden; when the client starts before the server activates the resumed save, or `startPick` takes the `pick == false` path, nothing shows it (only `close()` does, and the picker was never open). Acceptance (b) fails.
17. **SavePicker.client.lua**: add `local function showSavesWhenPlaying()`: if `CompanyReady == true`, `ActiveSaveId ~= nil` and `not picker.Visible` → `savesButton.Visible = true` (never hides). Call it: at the end of the `CompanyReady` handler; first line of the `ActiveSaveId` handler (before the early return); script start: replace the `elseif ActiveSaveId ~= nil then savesButton.Visible = true` branch by an unconditional `showSavesWhenPlaying()` after the `if` chain. Steps 9 and 8 otherwise unchanged.
18. **SavePicker.client.lua** `joinByCode`, `SaveInUseElsewhere` branch: `LotTap.close()` before `JoinPad.close()` (fixes review point 1: no auto-claim of the own save during a slow teleport; a failed teleport opens the picker via `SaveTeleportError` as today).

Rulings on the other review points:
- (2) Accepted behaviour, wording settled: "lot tap only for a never-played save" applies to the auto-start (`StartPickSaveId`). A `PlotPickSaveId` arrival came to this server only to get a free lot (pre-KID1 it saw the PlotPicker carousel there), so it gets the lot tap whatever `lastPlayedAt` is; `Save.Plots` still decides `pick`.
- (3) Accepted behaviour: a returning player whose resume finds no free lot takes the existing `ServerFull`/teleport path at join (Acceptance (c), unchanged); a failed teleport sets `SaveTeleportError` → picker with error. No follow-up.

Tests: no headless change; expect `952/952` and `lune run tools/check.luau` PASS.

**Playtest M6 (desktop only; no server change).**
1. Forced order, one client call in Play Solo after the resume (server `CompanyReady == true`, picker hidden): `R = G.HudRailUI.Rail.SavesButton`; set `R.Visible = false`; `LocalPlayer:SetAttribute("CompanyReady", false)`; wait 0.1 s; `LocalPlayer:SetAttribute("CompanyReady", true)` (local-only attributes fire the client handlers like a late server activation); wait 0.1 s; PASS when `R.Visible == true` and `G.SavePickerUI.Picker.Visible == false`. Print both.
2. Cold start, 3 times: stop/start Play Solo; poll ≤ 20 s client `R.Visible == true` while server `ActiveSaveId` = last save; one screenshot.
3. M4 slow-teleport check is BLOCKED in Studio (TeleportService); covered by reading step 18.
**Re-run:** M6 only, plus the smoke run (client start flow changed). M1–M5 stand.
Acceptance adds: M6 PASS.

## Out of scope
HUD "More" (KID2); shortening existing texts and the text-length check (KID3); aerial camera/spawn (ONB2); the PlotPicker carousel; the teammate finder.
