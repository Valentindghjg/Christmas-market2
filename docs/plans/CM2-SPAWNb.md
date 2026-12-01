# CM2-SPAWNb — Join from the air, client: lot picker, save panel, switch on

Written by: `planner-high`. Implemented by: `implementer-high`. Pipeline: skill `cm2-task`. Everything below is decided; anything missing → stop and report.
Second half of CM2-SPAWN. Depends: CM2-SPAWNa (`Save.Lots/Hold/Release/Start`, `EntranceSpawn`, `JoinSaveId`, hook `leaveSave`), CM2-KID3c.

## Goal
A joining player picks a lot from the air, then a save, and plays after 2 taps; the character appears at the lot entrance.

## Source of truth
PRODUCT_SPEC "Join flow"; DECISION_LOG "join flow: lot first, then save", "UI v3 HTML mockup approved"; mockup `docs/ui-mockup/index.html` `#s1`, `#s2`, `#s2b` (layout, sizes, order, colour roles; backgrounds not built); backlog CM2-SPAWN (a)-(f).

## Implementer tier
Tier: M. Reason: client UI and a join state machine across PlotPicker, SavePanel and SavePicker; server: flag flip, deletions and the A1 character lifecycle (no save, money, validation or lock change).

## Skill checks
- gui: buttons ≥ `UiTheme.MinTouch`; inside `CoreUISafeInsets`; phone panel ≤ 70 % width, ≤ 80 % height; close destroys what it built (no leaks over two cycles); the server, not the tap, refuses taken plots.
- input: `Activated` for buttons; keys ←/→ and A/D, gamepad L1/R1 browse, Enter/ButtonA picks (ContextActionService, unbound on close).
- localization: text only via `Localization.lua` keys (en + de); label ≤ 3 words, hint ≤ 6, toast ≤ 5; save names are player text (`playerText = true`).
- networking: existing `request` helper (nil while in flight → ignored).
- world: outline and label client-only, dashes `CanCollide/CanQuery/CanTouch = false`.

## Files
| File | New/Change |
|---|---|
| `src/client/PlotPicker.lua` | Change: reference layout, join mode, outline, label, camera ease |
| `src/client/SavePanel.lua` | New |
| `src/client/SavePicker.client.lua` | Change: join orchestration; LotTap removed |
| `src/client/LotTap.lua`, `tests/studio/Cases/StartFlow_Test.lua` | Delete |
| `src/shared/GameConfig.lua` | Change: `AirJoin = true`; remove `AutoClaimSeconds`, `FallbackPickerSeconds` |
| `src/shared/UiTheme.lua` | Change: `UiTheme.PlotPicker`, new `UiTheme.SavePanel` |
| `src/shared/Localization.lua`, `tests/studio/Cases/Localization_Test.lua` | Change: keys below; `plotPicker`, `lotTap` off `DEFERRED` |
| `src/server/main.server.lua`, `Services/SaveSlotStart.lua`, `Services/StudioTestService.lua` | Change: step 5 deletions; A1.2 |
| `Services/AirSpawn.lua`, `Cases/AirSpawn_Test.lua`; `Cases/JoinFlow_Test.lua` | New; Change (A1) |
| `tests/studio/Playtest/Support/Base.lua`, `Steps/StartFlow.lua`, `tests/headless/run.luau` | Change: steps 6-7; `AirSpawn` in the module map; drop `StartFlow_Test` if listed |

## Data and config
- `GameConfig.Start = { AirJoin = true, HoldSeconds = 60, EntranceOutside = 4, LotRefreshSeconds = 3, JoinPadDigits = 5 }`.
- `UiTheme.PlotPicker` (existing keys stay; mockup px at 1920×1080): `titleText = 88`, `numberText = 46`, `arrowSize = {140, 180}`, `arrowInset = 36`, `cardSize = {780, 334}`, `cardBottom = 16`, `statusText = 72`, `lineText = 30`, `pickSize = {560, 100}`, `pickText = 46`, `hintText = 24`, `labelOffset = 18` (studs), `labelSize = {300, 60}`, `dashLength = 4`, `dashGap = 3`, `dashWidth = 0.6`, `dashColor = {246, 199, 102}`, `panelShift = 30` (studs, target shift so the plot sits left of the panel), `easeSeconds = 1.2`.
- `UiTheme.SavePanel`: `displayOrder = 22`, `size = {800, 1040}`, `inset = 20`, `titleText = 78`, `subText = 32`, `tabHeight = 76`, `tabText = 30`, `emblem = 112`, `nameText = 46`, `statText = 27`, `renameSize = {148, 56}`, `startHeight = 100`, `startText = 46`, `trashWidth = 118`, `newHeight = 112`, `newText = 42`, `bottomHeight = 64`, first visit: `firstEmblem = 260`, `firstStartHeight = 150`, `firstStartText = 72`.
- Scale: every px value × `s`, `s = math.clamp(math.min(W / 1920, H / 1080), 0.5, 1)` (W, H = safe-area size from `UiKit.onLayout` metrics); text ≥ 14 px; button heights ≥ `MinTouch`. Panel width `min(800s, 0.42 W)` desktop, `min(800s, 0.70 W)` when `compact`; height `min(1040s, 0.96 H)`, compact `≤ 0.80 H`; cards scroll.
- Colours: Pick, Start, active tab `Colors.Pine`; other tabs, Rename, Join friend, Back cream; New save `Colors.Gold`; trash `Colors.Red`; Available pine, Taken red; lot number gold.

## Steps
1. **Localization** (en / de; remove the old `plotPicker*` keys not listed, all `lotTap*`):
   - Labels: `plotPickerTitle` Choose your lot / Wähle deinen Platz; `plotPickerNumber` Lot %d of %d / Platz %d von %d; `plotPickerLotLabel` Lot %d / Platz %d; `plotPickerFree` Available / Frei; `plotPickerTaken` Taken / Belegt; `plotPickerFull` All lots taken / Alles belegt; `plotPickerPick` Pick / Nehmen; `plotPickerElsewhere` Play elsewhere / Woanders spielen; keep `plotPickerPrev`, `Next`, `Back`, `Moving`; `savePanelTitle` Your tree lots / Deine Baumplätze; `savePanelTitleFirst` Your tree lot / Dein Baumplatz; `savePanelTabSolo`, `Duo`, `Trio`, `Quad` Solo, Duos, Trios, Quads (de same); `savePanelStart` Start / Start; `savePanelNew` + New save / + Neuer Spielstand; `savePanelRename` Rename / Umbenennen; `savePanelBack` Back / Zurück; `savePanelTeamOf` %s's team / Team von %s; `savePanelDelete` Delete / Löschen; `savePanelKeep` Keep / Behalten.
   - Hints: `plotPickerFreeLine` Ready for you / Bereit für dich; `plotPickerTakenLine` Try another one / Nimm einen anderen; `plotPickerHint` ← → or A/D / ← → oder A/D; `savePanelHint` Pick a save / Wähle einen Spielstand; `savePanelFirstHint` Your first lot is ready! / Dein erster Platz ist bereit!; `savePanelEmpty` No saves here / Hier kein Spielstand; `savePanelDeleteAsk` Delete this save? / Spielstand löschen?
   - Toast: `plotPickerTakenToast` Taken! Pick again / Belegt! Nimm einen anderen.
   In `Localization_Test`: remove `"plotPicker"`, `"lotTap"` and their comment from `DEFERRED`; add each key to `LABEL_KEYS`, `HINT_KEYS` or `TOAST_KEYS` by its class; remove the `lotTap*` keys from any key list in that file.
2. **PlotPicker.lua** (rewrite of the view; browse/camera/`controls()` helpers kept). ScreenGui `PlotPickerUI`. Elements: `Title`, `Number` (top-centre, `Number` 6 px under `Title`), `Prev`/`Next` arrow tiles (cream cards, text `plotPickerPrev`/`plotPickerNext` at `numberText` size; AnchorPoint (0, 0.5)/(1, 0.5) at mid-height, `arrowInset` from the safe edges), `Card` (AnchorPoint (0.5, 1) bottom-centre, `UiKit.window` + `UiKit.snowCap`) with `Status`, `Line`, `Pick`, `Hint` stacked centre.
   - API: `PlotPicker.openJoin(request, callbacks: { onHeld: (data: any) -> (), preferPlotId: string? })` and the existing `PlotPicker.open(saveId, choices, request, callbacks)` (in-game switch / Save.Plots path); `close()`, `isOpen()`, `frame(plotId: string?)` (under the save panel: hides the screen elements, keeps outline and label, camera on the plot with `panelShift`; nil → `CFrame.lookAt(Vector3.new(0, 120, 120), Vector3.zero)`, no outline), `exitToCharacter()`.
   - Join mode: `Save.Lots` on open, every `LotRefreshSeconds` while open and after a refused pick; index starts at `data.startIndex` (or the row of `preferPlotId` when free). Browse: `LotChoice.step(index, ±1, total)`; focus tweens the camera as today and rebuilds the outline and label.
   - Status per row: free → `plotPickerFree` + `plotPickerFreeLine`, Pick enabled; taken → `plotPickerTaken` + `plotPickerTakenLine`, Pick disabled (`UiKit.setEnabled`). No row free → `Status` = `plotPickerFull`, Pick shows `plotPickerElsewhere` and calls `callbacks.onHeld({ plotId = nil, elsewhere = true })` without a request.
   - Pick (join): text `plotPickerMoving` while in flight; `Save.Hold {plotId}` ok → `frame(plotId)`, `onHeld(data)`; `PlotTaken` → toast `plotPickerTakenToast` (2 s, `UiKit.animateToast`), refresh; other error → toast with `Localization.saveErrorKey(code)`.
   - Pick (switch mode): `Save.Play {saveId, plotId}` directly (Yes/No confirm removed); `PlotTaken` → toast + `Save.Plots` refresh.
   - Outline: Folder `LotOutline` under `workspace.CurrentCamera`, neon dashes (`dashLength` × 0.2 × `dashWidth`, gap `dashGap`) on the four top edges of `Plots[plotId].LotGround`, 0.15 above; rebuilt per focus. Label: BillboardGui `LotLabel` in PlayerGui, `Adornee = LotGround`, `AlwaysOnTop`, offset `(0, labelOffset, 0)`, white outlined text: status word, under the panel `plotPickerLotLabel`.
   - `exitToCharacter()`: destroys screen, outline, label; waits ≤ 10 s for `HumanoidRootPart`, tweens the camera over `easeSeconds` to `root.CFrame * CFrame.new(0, 6, 14)` looking at the root, then `Custom` + `CameraSubject = humanoid`, controls on (no root → `Custom` at once).
3. **SavePanel.lua** (ModuleScript, ScreenGui `SavePanelUI`). API: `open(data, callbacks: { request, onBack: () -> (), onJoinFriend: () -> (), onLost: () -> (), teleportTo: (payload) -> () }, options: { live: boolean?, preferSaveId: string? })`, `close()`, `isOpen()`, `showError(text)`, `refresh()` (Save.List → rebuild). `data` = the `Save.Hold` data (`saves`, `firstVisit`, `maxSaves`, `plotId`); `live = true` (JoinSaveId) or the elsewhere case: no hold, `data` from `Save.List`.
   - `Panel` right side (AnchorPoint (1, 0.5), `inset` from the safe right edge), `UiKit.window(Panel, { garland = true })`, `UiKit.snowCap`; children top to bottom: `Title`, `Subtitle`, `Tabs` (`Tab_Solo`, `Tab_Duo`, `Tab_Trio`, `Tab_Quad`, equal width), `Cards` (ScrollingFrame), `NewSave` (full width), `Bottom` (`JoinFriend` `joinFriendButton`, `Back` `savePanelBack`, half width each), `Error` label, `Confirm` overlay.
   - Card `Card_<saveId>` (`UiKit.card`): `Emblem` (`UiKit.iconBadge(card, "tree", emblem, "Red", "Gold")`), `Name` (Owner: save name, player text; Member: `savePanelTeamOf` with `ownerName`), `Stats` (`saveRowElsewhere` when `row.elsewhere`, else hidden; see Out of scope), `Rename` (Owner only; Name becomes a TextBox, Enter → `Save.Rename`, then `refresh()`), `Start`, `Trash` (Owner only) → `Confirm` (`savePanelDeleteAsk`, `savePanelDelete` red, `savePanelKeep` cream) → `Save.Delete {saveId, confirmName = row.name}` → `refresh()`.
   - Tabs filter by `row.size`; initial tab = size of the `preferSaveId` row, else of `saves[1]`, else Solo. The `preferSaveId` card, else the first (last played; `saves` come sorted), and its Start get `UiKit.setSelected(…, true)`. Empty tab → `savePanelEmpty`.
   - `NewSave` → `Save.Create {size = activeTab}` (no name) → `refresh()`; disabled at `#saves >= maxSaves`.
   - First visit (`data.firstVisit`): `savePanelTitleFirst`, `savePanelFirstHint`, big `Emblem` (`firstEmblem`), one `Start` (full width, `firstStartHeight`) sending `Save.Start {}`; no tabs, cards, NewSave; `Bottom` stays.
   - Start: A1.1. Also `startSave(saveId: string)` (A1.1 Start of that save) and `holding(): boolean` (not `live`, not elsewhere).
   - `Back` → `Save.Release` (result ignored) → `close()`, `onBack()`. Back hidden with `live = true`.
4. **SavePicker.client.lua**:
   - Remove every `LotTap` use, `startPick`, `onStartPick`, the `StartPickSaveId` handler, the `FallbackPickerSeconds` delay and `playArrival`.
   - `joinFlow()`: runs when `ProfileReady`, `ActiveSaveId == nil`, `CompanyError == nil` and nothing open: `JoinSaveId` → `PlotPicker.frame(nil)`, `SavePanel.open(Save.List data, cb, { live = true, preferSaveId = JoinSaveId })`; else `PlotPicker.openJoin(request, { preferPlotId = nil, onHeld = onHeld })`, with `PlotPickSaveId` (no-free-plot arrival) passed as `preferSaveId` to the panel. `onHeld(data)`: `data.elsewhere` → panel from `Save.List` with `live = true` but Back visible (returns to the picker); else `SavePanel.open(data, cb, { preferSaveId = PlotPickSaveId })`. `cb.onBack` / `cb.onLost` → toast (onLost only) and `PlotPicker.openJoin` again; `cb.onJoinFriend` → `openJoinPad()`.
   - Script start and the `ProfileReady` handler call `joinFlow()` (CompanyError → picker `open()` + error).
   - `ActiveSaveId` set → `SavePanel.close()`, `PlotPicker.exitToCharacter()`, `JoinPad.close()`. `CompanyError` during the join flow → `SavePanel.showError` if open, else picker `open()` + error.
   - `joinByCode` success: see A1.3; the in-game "Saves" list, team, finder and the switch path through `PlotPicker.open` stay.
5. **main.server.lua**: delete `startPlayer` and its StudioTestService dependency; `onPlayerAdded` ends with the AirJoin block from SPAWNa (no `else` branch); activation handler drops `StartPickSaveId`; the StudioTestService context drops `startPlayer = startPlayer`. **SaveSlotStart**: delete `startChoice`, `_startChoice`; header comment: "Start save choice and auto-create, used by Save.Start (CM2-SPAWN)". **StudioTestService**: delete `startPick`, `startPlayer`.
6. **Base.lua** actor start (replaces the KID1 wait): after `ProfileReady`, when `ActiveSaveId == nil` and `CompanyError == nil`: `call("saveAction", {userId, action = "Save.Lots", payload = {}})`, hold `plots[startIndex].plotId` (`Save.Hold`), then `Save.Start {}`; then poll ≤ 30 s for `CompanyReady == true` or `CompanyError`; timeout → `emit("NOTE start flow not settled")`.
7. **Steps/StartFlow.lua** → `addStep("81", "JOIN_FLOW", { "03" }, …)`: (1) `leaveSave` R; S holds a free plot P; R `Save.Hold P` → `PlotTaken`; S `Save.Release`; R holds P; R `Save.Start {saveId = ctx.saveA}` → within 20 s `ActiveSaveId == ctx.saveA`, `PlotId == P`, character root within 6 studs of `Plots[P].EntranceSpawn`, `LookVector` dot the spawn's > 0.7; funnel 1..4. (2) hook `respawn` → within 10 s the new root within 6 studs of it. Returns `"join P, entrance spawn, respawn ok"`.

## Amendment A1 (2026-12-01, SPAWNa review at 7d49135)
1. **Failed Start loses the hold** (confirmed). Client fix, SavePanel Start: buttons off in flight; `Save.Start {saveId}` (first visit `{}`); ok → `close()`; `SaveInUseElsewhere` → `teleportTo({ saveId })`; `PlotTaken` → `close()`, `onLost()`; other code (incl. `NoHold`) while `holding()`: `Save.Hold {plotId = data.plotId}`; not ok → `close()`, `onLost()`; ok → its `data` replaces the panel data, rebuild (keep tab), then `NoHold` → same Start once more (second failure: no re-hold), other → `showError(localized(Localization.saveErrorKey(code)))`, buttons on. Not `holding()`: `showError`, buttons on.
2. **Dead character without a lot** (confirmed). New pure `AirSpawn.lua`: `needsCharacter(character: any): boolean` = nil, no `FindFirstChildOfClass("Humanoid")`, or its `Health <= 0` (uses only that call and `.Health`); `afterDeath(plotId: unknown): "Respawn" | "Clear"` (string → Respawn). main.server.lua, AirJoin: Died delay (guards stay) → Respawn `player:LoadCharacter()`, Clear `player.Character = nil; character:Destroy()`. Activation: `if AirJoin and AirSpawn.needsCharacter(player.Character) then task.spawn(player.LoadCharacter, player) elseif player.Character then task.spawn(spawnAtClaimedPlot, …) end`.
3. **Join friend ignores the held lot** (confirmed: `claim` skips the own hold). Client fix, `joinByCode` success: `SavePanel.holding()` → `JoinPad.close()`, `SavePanel.startSave(saveId)` (`claimHeld`; a live session attaches); else `SavePanel.close()`, `play({saveId})`. Join `SaveInUseElsewhere` while `holding()`: `Save.Release`, then teleport.
Points 1, 3: no server change.

## Amendment A2 (2026-12-01, implementer questions)
1. **Step 81** uses `ctx.S2` (never `_active`; profile opens on demand). Rewrite `Steps/StartFlow.lua` (header: CM2-SPAWN join flow), `u2 = S2.userId`: `saveActAs(u2, "Save.Release", {})`; `leaveSave` R; `funnelReset` R; P = first `free` row of `saveActAsOk(u2, "Save.Lots", {})`; `saveActAsOk(u2, "Save.Hold", {plotId = P})`; `saveRefused("Save.Hold", {plotId = P}, "PlotTaken")`; `saveActAsOk(u2, "Save.Release", {})`; `saveActOk("Save.Hold", …)`; `saveActOk("Save.Start", {saveId = ctx.saveA})`; then the step-7 checks, funnel 1..4 as before, respawn; last `R.plotId = P`.
2. **Phone save panel**. With `m.compact` SavePanel uses fixed px `UiTheme.SavePanel.compact = { top = 26, side = 12, gap = 6, bottomPad = 8, button = 44, start = 48, cardPad = 6, emblem = 40, nameText = 16, statText = 14, buttonText = 15, startText = 18, hintText = 18, firstStart = 52 }`.
   - Pure `UiTheme.savePanelCompactRows(panelHeight: number, errorLines: number)` → `{ tabsY, cardsY, cardsHeight, errorY, bottomY, cardHeight }`: `bottomY = H − bottomPad − button`; `errorH = errorLines > 0 and errorLines·statText + 4 or 0`; `errorY = bottomY − (errorH > 0 and errorH + gap or 0)`; `tabsY = top`; `cardsY = top + button + gap`; `cardsHeight = max(0, errorY − gap − cardsY)`; `cardHeight = 3·cardPad + button + start`. `arrange()` uses it (errorLines 2 with an error).
   - List: `Title`, `Subtitle` hidden; `NewSave` reparented into `Cards` (LayoutOrder 1000000, height `button`; back to `Panel` on desktop); `render()` clears only `Card_*` and the empty label. Card row 1 at `cardPad`: Emblem, Name/Stats at x = cardPad + emblem + 8, Rename `buttonPx(renameSize[1])` × `button`, text 14; row 2 at 2·cardPad + button: Start (`start` high), Trash `button` wide.
   - First visit: Subtitle (`savePanelFirstHint`, `hintText`) at `top`; Start `firstStart` high at `bottomY − gap − firstStart`; emblem = min(px(firstEmblem), free space between), centred, omitted below 40. Confirm: ask 16 px, buttons `button`.
   - Computed: 666×316 → panel 400×252, cards 118 ≥ card 110, emblem 82; 666×374 → 299, 165, 129. PlotPicker fits at both: no change.
3. **Start**: never `setSelected`; stays `Colors.Pine`, cream text whenever enabled (drop `StartButton.selected`). Selection = `UiKit.setSelected(card, true)`; J4 checks card `KitSelected`. Switch mode keeps `Back` + ButtonB; `plotPickerBack` into `LABEL_KEYS`.
4. **Confirmed**: `savePanelNew` exemption, added asserts, all implementer decisions, except: first-visit `SaveInUseElsewhere` with no `saves[1]` → `showError`; delete `UiTheme.lotTapBannerBox`, `expectBannerBox` and its 2 tests (`plotPickerLayout` stays: UI3 baselines). `frame()`, also `frame(nil)`, counts as holding the camera.
5. **Test** UiTheme_Test "compact save panel keeps a whole card on a phone": H 252, 299, errorLines 0 → `cardsHeight ≥ cardHeight`, `bottomY + 52 == H`; H 252, errorLines 2 → `cardsHeight ≥ 44`. Count 978 − 2 + 1 = 977.

## Tests (headless)
| File | Test name | Asserts |
|---|---|---|
| Localization_Test | keeps panel texts within the kid-simple limits (CM2-KID3) | covers `plotPicker*`, `savePanel*`; `lotTap*` gone |
| JoinFlow_Test | a failed start frees the lot; holding it again starts there | Hold Plot_04, `companyStore.failCount = 99`, Start fails; no hold, Plot_04 free; failCount 0, Hold + Start → Plot_04 |
| JoinFlow_Test | a joined save starts on the held lot | USER plays a Duo, takes its `inviteCode`, leaves; OTHER Join, Hold Plot_05, Start {saveId} → Plot_05, no hold |
| AirSpawn_Test | needsCharacter: missing, no humanoid, dead, alive | nil, no Humanoid, Health 0 → true; 100 → false |
| AirSpawn_Test | afterDeath respawns only on a lot | "Plot_01" → Respawn; nil, 5 → Clear |
StartFlow_Test deleted (covered by JoinFlow_Test). Count: `<after SPAWNa> − 9 + 4`.

## Playtest (Studio, via playtester)
Studio now. Smoke run + step `81 JOIN_FLOW`, then by hand in Play Solo (`G` = PlayerGui, `H` = `LocalPlayer.StudioUiHook`).
- J1 Air join: stop and start Play Solo; before any tap: `LocalPlayer.Character == nil`, `G.PlotPickerUI` visible, `workspace.CurrentCamera.CameraType == Scriptable`, `LotOutline` has dashes, `LotLabel` text "Available"; screenshot desktop.
- J2 Wrap: `Prev` until "Lot 1 of 6", once more → "Lot 6 of 6"; `Next` → "Lot 1 of 6"; D/A move one step.
- J3 Taken: server `T:Invoke("saveAction", {userId = S, action = "Save.Hold", payload = {plotId = <shown plot>}})`; within `LotRefreshSeconds + 1` s Status "Taken", `Pick` disabled; release it.
- J4 Returning path: Pick → `G.SavePanelUI` visible, first card is the last-played save with Start selected; press its Start → `ActiveSaveId` set, character at the EntranceSpawn, camera `Custom` after ≤ 2 s; screenshot of panel and landing.
- J5 Back: stop/start Play Solo; Pick → panel → `Back` → picker; server `Save.Lots` shows the plot free.
- J6 First visit: client command bar `require(LocalPlayer.PlayerScripts.Client.SavePanel).open({ firstVisit = true, saves = {}, maxSaves = 50, plotId = "Plot_01" }, <stub callbacks>)` → one big Start, no tabs; screenshots; close. A real first visit (Clients and Servers Player1) if its profile loads, else BLOCKED (JoinFlow_Test covers it).
- J7 Phone: Device emulator 666×374 landscape: J1 picker and J4 panel screenshots; `H:Invoke("probe", "PlotPickerUI")` and `("probe", "SavePanelUI")` → 0 problems on desktop and phone.
- AirJoin=true: J1, J4 cover no autoload, activation load, EntranceSpawn. J8: kill (`Humanoid.Health = 0`) → new character at the EntranceSpawn within `RespawnTime + 2` s.
- J9 (A1.2): `T:Invoke("leaveSave", {userId})`, kill → after `RespawnTime + 1` s `Character == nil`, model gone; Play from the Saves list → alive at the EntranceSpawn. Then `leaveSave`; one command-bar line: kill + `saveAction` `Save.Play {saveId}` → after 3 s `Health > 0` at the EntranceSpawn.
- J10 (A1.1): Pick lot P → panel; `saveAction` `Save.Release` for me; Start → `PlotId == P`, no toast. Load failure after the claim: headless only.
- J11 (A1.3): session 1 a Duo save, note its code (Team panel); restart Play Solo; `Next` to lot P, Pick → `JoinFriend` → own code → `PlotId == P`.
- `JoinSaveId`, `PlotPickSaveId`, teleport, two clients, "server full": BLOCKED → JoinFlow_Test + CM2-RC8.

## Acceptance
- `lune run tools/check.luau` PASS; count as above.
- Backlog CM2-SPAWN (a)-(f) together with SPAWNa; J1-J11 PASS or precisely BLOCKED; A1 points 1-3 as above.

## Out of scope
Stat line day · cash · rating (needs a profile summary; follow-up CM2-SAVESTAT, tier L); the in-game "Saves" list keeps its KID3c look; UIREF tasks.
