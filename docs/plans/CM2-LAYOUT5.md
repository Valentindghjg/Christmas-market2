# CM2-LAYOUT5 — Layout mode a 5-year-old can use

`planner-high` -> `implementer-opus`, pipeline `cm2-task`. All decided; anything missing: stop and report.

## Goal
One tap on the Layout tile opens layout mode even with a panel open; a tap outside a panel closes it. Movable things glow, a hint names the action and Done, every tap selects or gives a reason, a big green Done leaves; mouse and touch alike.

## Source of truth
Backlog entry CM2-LAYOUT5 (owner ~01:55, repro @ 6091984, acceptance (a)-(i)); DECISION_LOG 2026-12-04 (CM2-LAYOUTFIX); plans CM2-DECORPLACE, -LAYOUTFIX, -LAYOUTCAM.

## Root cause (repro)
`UiKit.actionTilesShown()` hides the action row while any modal is held, so under `QuestPanel` the tile is gone and the click lands on the panel (DisplayOrder 15, Active); no panel closes on an outside click.

## Rulings (planner-high)
| # | Ruling |
|---|---|
| R1 | **Light panels** (`ModalCoordinator.Light`): Quests, Shop, Decor, DecorCrate, Event, Advent, Music, Radio, Team, LotManager. Under them the action tiles stay visible (`HudRailUI`, DisplayOrder 5: a panel still draws over any overlap); a tap on the visible tile part opens Layout, whose claim closes the panel. Other modals (Layout, Stocking, DecorPlace, BreakAreaMode, JoinPad, Finder, Offer, Community, ReturnPanel): tiles hidden as today. Centring (CM2-UICENTER) unchanged. Amends the 2026-12-04 note "tiles hidden while any window is open" for light panels. |
| R2 | **Outside tap closes** a light panel or the computer tray: a MouseButton1 or Touch press that began unprocessed (not on any Active GUI) and ended within 12 px of its start. Off with a focused TextBox, `GuiService.MenuIsOpen` or a running tutorial (`TutorialStep` not "Done"/"Skipped"); never for R1's other modals. The closing tap only calls the panel's close, never a button, so no Shop.Prompt or purchase prompt can open; ProximityPrompt buttons and the thumbstick are processed GUI and keep working; the world tap is not consumed (no world-tap handler runs under a light panel: modes are modals its claim closed). A drag (>= 12 px) closes nothing. |
| R3 | No L key (CM2-LAYOUTFIX owner decision stands); (a)'s "key L" is void. |
| R4 | **Select first**, mouse and touch alike: a tap on an own movable thing selects it (outline, bar Move/Turn/Put away/Done); Move starts the DECORPLACE ghost. Supersedes LAYOUTCAM C1 and the LAYOUTFIX press-drag item. |
| R5 | Hint = the bar's reason line, set by `render` on open; Body (desktop) / Small (compact), DarkText; a reason is red with the error badge. |
| R6 | Glow: a pulsing client `Highlight` per own Decor model (max 24; Roblox renders 31), none on the selected one. |
| R7 | No save, schema, remote or server change. |

## Implementer tier
Tier: L. Reason: input routing across all panels; cause confirmed on desktop only, a touch cause still unknown.

## Skill checks
- roblox-input: filter `gameProcessedEvent`; outside taps only from unprocessed presses; ignore while a TextBox is focused or `GuiService.MenuIsOpen`.
- roblox-input: hint text from `UserInputService.PreferredInput` read at render time, not a cached `TouchEnabled`.
- roblox-input: the outside close never forwards a press to any button.
- roblox-gui: new connections into `current.connections`, glows destroyed in `close`; 10 cycles leave one `LayoutModeUI`, no `LayoutGlow`.
- roblox-gui: touch targets >= `UiTheme.HitMin` (44); bar fits 844x390 (`reason.TextFits`).
- roblox-gui: `Active` matches the enabled look; client only, the server checks every `Decor.Move`/`PickUp`.
- roblox-localization (policy 10): text only via the keys below (en, de).

## Branch and sequencing (freeze Sun 2026-12-06 ~12:00 CET)
- Branch `wip/CM2-LAYOUT5` from `main` if CM2-DECORPLACE is merged, else from `wip/CM2-DECORPLACE`; rebase onto `main` once DECORPLACE merges.
- **Phase 1 (core, commit 1)** = steps 1-5, no DECORPLACE module; must cherry-pick cleanly onto `main` without DECORPLACE (keys right after `layoutGone` per language; run.luau block right after the LAYOUTFIX block). Studio 1-4.
- **Phase 2 (commit 2)** = steps 6-9, needs DECORPLACE (`PlaceGhost.mouseRay`/`screenRay`, `PlacePointer.isTap`). Studio 5-8.
- Phase 2 not reviewer-COMMITTED by Sun 08:00 CET: phase 1 alone into RC10 if green (cherry-picked if DECORPLACE is parked); phase 2 after the ad from the wip branch.

## Files shared with CM2-DECORPLACE
| File | DECORPLACE | LAYOUT5 |
|---|---|---|
| `src/shared/Localization.lua` | 2 keys near `decorGoodSpot` | 8 keys after `layoutGone` (en, de) |
| `tests/headless/run.luau` | LAYOUTCAM needle, own block | block after LAYOUTFIX's |
| `docs/TEST_PLAN.md` | §3b bullet | 2 layout lines (R4), 1 bullet |
| `src/client/PlaceGhost.lua`, `src/shared/PlacePointer.lua` | creates | reads only (phase 2) |
| `src/client/DecorPlaceMode.lua`, `StockingMode`, `GameConfig.lua` | changes | **not touched** |

## Files
Change: `src/shared/ModalCoordinator.lua`, `src/client/UiKit.lua`, `src/shared/LayoutView.lua`, `src/client/LayoutMode.lua`, `src/shared/Localization.lua`, `tests/studio/Cases/ModalCoordinator_Test.lua`, `LayoutView_Test.lua`, `Localization_Test.lua`, `tests/headless/run.luau`, `docs/TEST_PLAN.md`. Nothing new.

## Data and config
- `ModalCoordinator.Light`: frozen `{ [id] = true }` of R1's 10 ids; `ModalCoordinator.OutsideTapPixels = 12` (PROVISIONAL).
- `LayoutView.CONFIG` adds (PROVISIONAL): `GlowMax = 24, GlowPeriod = 1.2, GlowFillMin = 0.55, GlowFillMax = 0.85, GlowOutline = 0.3, GlowColor = { 255, 214, 102 }`.
- Localization en / de:

| Key | en | de |
|---|---|---|
| layoutHintClick | Click a decoration to move it, then Done. | Klicke auf eine Deko zum Verschieben, dann Fertig. |
| layoutHintTap | Tap a decoration to move it, then Done. | Tippe auf eine Deko zum Verschieben, dann Fertig. |
| layoutHintSelected | Move, turn or put away. Then Done. | Verschieben, drehen oder wegräumen. Dann Fertig. |
| layoutReasonFixed | That one can't move. | Das kann nicht bewegt werden. |
| layoutReasonNotYours | That belongs to another player. | Das gehört einem anderen Spieler. |
| layoutReasonOutside | Only things on your lot can move. | Nur Sachen auf deinem Grundstück gehen. |
| layoutReasonGround | Nothing there. Pick a decoration. | Da ist nichts. Nimm eine Deko. |
| layoutReasonBusy | One moment, please. | Einen Moment bitte. |

`layoutPick` stays (tested).

## Steps — phase 1
1. **ModalCoordinator** (pure, `--!strict`): the two constants above; `export type OutsideAction = "closeModal" | "closeComputer" | "none"`;
   - `ModalCoordinator.tilesShown(held: string?): boolean` -> `held == nil or ModalCoordinator.Light[held] == true`.
   - `ModalCoordinator.outsideAction(held: string?, computerOpen: boolean, processed: boolean, movedPixels: number, tutorialActive: boolean): OutsideAction` -> "none" if `processed or tutorialActive or movedPixels >= OutsideTapPixels`; "closeComputer" if `computerOpen`; "closeModal" if `held ~= nil and Light[held]`; else "none".
2. **UiKit**: `actionTilesShown()` becomes `not railHidden and ModalCoordinator.tilesShown(UiKit.heldModal()) and not computerOpen`. Export `UiKit.actionTilesShown(): boolean` (same) and `UiKit.outsideCloseCount(): number`. In `ensureRail` (runs once) connect:
   - `InputBegan(input, processed)`, MouseButton1/Touch only; key = the InputObject (Touch) or `Enum.UserInputType.MouseButton1`; processed, focused TextBox or `GuiService.MenuIsOpen` -> `presses[key] = nil`; else `presses[key] = { position = input.Position, held = modals.held(), computer = computerOpen }`.
   - `InputEnded(input)`: take and clear `presses[key]`; return if nil or `held`/`computer` changed since; `step = player:GetAttribute("TutorialStep")`; `action = ModalCoordinator.outsideAction(p.held, p.computer, false, (input.Position - p.position).Magnitude, step ~= "Done" and step ~= "Skipped")`; closeComputer -> `UiKit.setComputerOpen(false)`, closeModal -> `modals.closeAll()`, each `outsideCloses += 1`. Nothing else.
3. **LayoutView**: `LayoutView.hintKey(selected: boolean, empty: boolean, touch: boolean): string` -> `"layoutEmpty"` if empty, `"layoutHintSelected"` if selected, `"layoutHintTap"` if touch, else `"layoutHintClick"`. `LayoutView.barButtons(inner: number, gap: number, maxUnit: number): (number, number)` -> `unit = math.max(0, math.min(maxUnit, math.floor((inner - 3 * gap) / 4.5)))`, `done = math.floor(1.5 * unit)`.
4. **LayoutMode, phase 1**:
   - `render`: `reason.Text = current.result or UiKit.localized(LayoutView.hintKey(model ~= nil, empty, UserInputService.PreferredInput == Enum.PreferredInput.Touch))`; then `UiKit.setStatusError(current.reason, current.result ~= nil)`; set `Active` of Move/Turn/PutAway to `enabled`.
   - `buildBar`: reason `TextColor3 = DarkText`, `TextWrapped = false`; DoneButton color `Colors.Valid`, `TextSize.Body`. `onLayout`: `reason.TextSize = if m.compact then UiTheme.TextSize.Small else UiTheme.TextSize.Body`; `local unit, done = LayoutView.barButtons(box.w - 2 * BAR_PADDING, BAR_GAP, BUTTON_MAX_WIDTH)`; button i (1-3) at x `BAR_PADDING + (i - 1) * (unit + BAR_GAP)`, width `unit`; Done at i = 4, width `done`; height `first.h`.
   - `layout` state adds `tilesShown`, `outsideCloses` (the two getters), `doneWidth`, `moveWidth` (AbsoluteSize.X; false when closed), `reasonFits` (`TextFits`), `reasonError` (ErrorBadge visible).
5. Keys, tests, run.luau block (phase 1 needles), TEST_PLAN bullet.

## Steps — phase 2
6. **LayoutView**: `export type PickKind = "Own" | "Fixed" | "Other" | "Ground" | "Outside" | "Busy"`; `LayoutView.pickReason(kind: PickKind): string?` -> Own nil, Fixed `layoutReasonFixed`, Other `layoutReasonNotYours`, Ground `layoutReasonGround`, Outside `layoutReasonOutside`, Busy `layoutReasonBusy`. `LayoutView.glowFill(t: number): number` -> `FillMax - (FillMax - FillMin) * (0.5 + 0.5 * math.sin(2 * math.pi * t / GlowPeriod))`.
7. **LayoutMode select-first and reasons**: replace `pick` and `choose` by `tapAt(current, ray: Ray?)`: nil ray -> return; `inFlight` -> kind Busy (selection kept); raycast `PICK_DISTANCE` with `Exclude {player.Character, workspace.CurrentCamera}`; `local kind, id = classify(current, result)`; `current.lastKind = kind`; Own -> `setSelection(current, id)`; else `setSelection(current, nil)`, `current.result = UiKit.localized(LayoutView.pickReason(kind) :: string)`, `render`. `classify` (in order): no hit -> Outside; in own `Decor` -> its child Model with string `PlacementId` -> Own, else Fixed; in own plot -> Ground if the part is PrimaryPart or a direct plot child, else Fixed; in `plot.Parent` (Plots) -> Other; else Outside. Mouse: InputBegan MouseButton1 -> `tapAt(current, PlaceGhost.mouseRay())`; touch tap -> `PlacePointer.isTap(...)` then `tapAt(current, PlaceGhost.screenRay(x, y))`; delete `TAP_SECONDS`/`TAP_PIXELS`. MoveButton keeps calling `move`. Update the header comment (select first, R4).
8. **Glow**: Mode gains `glows: { Highlight }`, `openedAt: number`, `lastKind: string?`. `refreshGlow(current)`: destroy old; Decor models sorted by `PlacementId`, skip `selected`, first `GlowMax`: `Highlight` `Name = "LayoutGlow"`, Adornee model, Fill/Outline color `GlowColor`, `OutlineTransparency = GlowOutline`, `DepthMode = Occluded`, parent `workspace.CurrentCamera`. Called at open, in `setSelection`, on the Decor rebuild. One tracked `RunService.RenderStepped` sets each glow's `FillTransparency = LayoutView.glowFill(os.clock() - openedAt)`. `close` destroys all glows.
9. **Hooks** (in `setStudioAction("layout")`): `pick <id>` = `setSelection` (tap result for a placement); `where <t>` / `tapat <t>`, t = a placementId, `lot` (PrimaryPart top centre), `fixed` (first BasePart of the plot's first non-`Decor` Model child by Name), `other` (nearest other plot's PrimaryPart), `sky` (camera + (0, 500, 0)); else `{ok = false, errorCode = "BadTarget"}`. `where` adds `at = {x, y, onScreen}` (`WorldToScreenPoint`); `tapat` runs `tapAt` on the camera-to-point ray. State adds `glow` (#glows), `pickKind` (`lastKind` or false). TEST_PLAN "Layout camera" / "Layout by tile only": `pick` selects, Move starts the ghost.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `ModalCoordinator_Test.lua` | light panels keep the tiles (CM2-LAYOUT5) | Light = the 10 ids, none of R1's other modals; `tilesShown(nil)` and `("Quests")` true, `("Stocking")` false; claim Quests then Layout -> Quests close ran once, `held()` "Layout" |
| same | outside tap action (CM2-LAYOUT5) | (Quests,false,false,0,false) closeModal; processed, moved 12, tutorial -> none; moved 11 -> closeModal; Stocking -> none; computer open (nil or Shop) -> closeComputer; nothing held -> none |
| `LayoutView_Test.lua` | hint key (CM2-LAYOUT5) | 4 rows: empty wins, selected, touch, click |
| same | bar buttons (CM2-LAYOUT5) | (406,6,160) -> 86,129; (1000,6,160) -> 160,240; (0,6,160) -> 0,0; 3·86+129+18 <= 406 |
| same | pick reasons (ph 2) | 6 kinds -> nil and the 5 keys |
| same | glow pulse (ph 2) | t 0 -> 0.70, 0.3 -> 0.55, 0.9 -> 0.85 (±1e-6) |
| `Localization_Test.lua` | has the LAYOUT5 keys | 8 keys, en and de, non-empty, en ≤ 49 chars |
| `run.luau` | client > layout for five-year-olds (CM2-LAYOUT5) | UiKit has `ModalCoordinator.tilesShown(`, `ModalCoordinator.outsideAction(`, `MenuIsOpen`; LayoutMode has `LayoutView.hintKey(`, `LayoutView.barButtons(`, `outsideCloses`; ph 2 adds LayoutMode `LayoutView.pickReason(`, `"LayoutGlow"`, `PlaceGhost.mouseRay(`, `PlacePointer.isTap(`, lacks `local TAP_SECONDS` |

Count: base (DECORPLACE or `main`) + 6 after phase 1, + 8 after phase 2. A "Layout tile" needle broken by R4: change only it.

## Playtest (Studio, via playtester)
Real clicks: `user_mouse_input` at GUI coordinates (no inset); state: `StudioUiHook:Invoke("layout", …)`; no keys. Setup: 92c hold (`ServerStorage.PlaytestHoldLayout`), `layout settle`; 1564x730; screenshot per step.
1. (a) Click QuestsButton -> `modal` "Quests", `tilesShown` true, tile visible. Click LayoutTile at (centre x, bottom − 10) -> `tileClicks` +1, `open` true, `modal` "Layout", QuestPanel hidden. Done. Same with Decor shop and LotManager.
2. (b) Quests: click its list -> stays; click the world at (width − 150, height / 2) -> closed, `outsideCloses` +1, `lastPress.processed` false. Shop: click a tab -> stays; world click -> closed, no purchase dialog, no `Shop.Prompt` in the server log. Quests: world drag 120 px -> stays; click ShopButton -> Shop open, `outsideCloses` unchanged.
3. (c)(e) Click LayoutTile -> within 0.5 s `reason` "Click a decoration to move it, then Done.", `reasonFits` true, `reasonError` false; `doneWidth` >= 1.4 × `moveWidth`, Done green with "Done"; click Done -> `open` false.
4. Runner smoke + 51, 91, 92c, 100 PASS.
5. (d) Open layout -> `glow` 3 (A, B, machine), screenshot shows the pulse; select A -> `glow` 2; Done -> no `LayoutGlow` under the camera.
6. (g) `layout where <A>`, click `at` -> `selected` A, `modal` "Layout", `ghost` false, reason "Move, turn or put away. Then Done."; click MoveButton -> `modal` DecorPlace; click a green spot (DECORPLACE flow) -> A moved, layout back with A selected.
7. (f) `where fixed` and `where lot`, click each -> `pickKind` Fixed / Ground, reasons as in the table, `reasonError` true, `selected` false; `tapat other` -> Other, `tapat sky` -> Outside.
8. 10 tile open/close cycles -> one `LayoutModeUI`, no `LayoutGlow`; LAYOUTFIX click list PASS (press-drag item: R4).
RC10 live check (8), owner's phone 844x390: steps 1-3, 5-7 by touch; glow frame time.

## Acceptance
- `lune run tools/check.luau` green with the counts above.
- (a) playtest 1 + tests; (b) 2 + tests; (c)(e) 3; (d) 5; (f) 7 + tests; (g) 6; (d)(g) also RC10 phone; (h) 4, 8, NOLAYOUT/LAYOUTFIX blocks; (i) checks; no `src/server`, save or remote file in the diff.

## Out of scope
Gamepad; panel layout or centring; a layout tutorial step (CM2-TUT5); tree ghosts (CM2-PLACEGHOST).

## Amendment 1 (2026-12-05, planner-high): hints within the kid-simple limit
Cause: check 1563/1564 FAIL, `Localization_Test` "keeps panel texts within the kid-simple limits (CM2-KID3)": keys without a word class allow 8 words; three en hints had 10, 10 and 11.
Decision: (b) shorten. Not (a): `ALLOW` is for error or legal text only. Not (c): no new class; 8 is the policy. The hints name the visible things and the button labels instead of the glow, so phase 1 reads right without phase 2; "decoration"/"Deko" as in `layoutPick`, Fixed things are not decorations. `layoutReasonGround` drops "glowing" too, so phase 2 uses one word for the same things.

| Key | en (words, chars) | de (words) |
|---|---|---|
| layoutHintClick | Click a decoration to move it, then Done. (8, 41) | Klicke auf eine Deko zum Verschieben, dann Fertig. (8) |
| layoutHintTap | Tap a decoration to move it, then Done. (8, 39) | Tippe auf eine Deko zum Verschieben, dann Fertig. (8) |
| layoutHintSelected | Move, turn or put away. Then Done. (7, 34) | Verschieben, drehen oder wegräumen. Dann Fertig. (6) |
| layoutReasonGround | Nothing there. Pick a decoration. (5, 33) | Da ist nichts. Nimm eine Deko. (6) |

Other four reason keys unchanged (all ≤ 6 words). Words counted as the test's `words()`.
Implementer changes:
- `src/shared/Localization.lua`: the 4 en and 4 de values above, byte-exact; no other key.
- Tests: none added or changed; `ALLOW` and the word classes untouched. Count stays base + 6 (phase 1), + 8 (phase 2); expected check 1564/1564 PASS in the worktree.
- `docs/TEST_PLAN.md`: no hint text there; unchanged.
- Studio: step 3 expects `reason` "Click a decoration to move it, then Done."; step 6 expects "Move, turn or put away. Then Done." (both already edited above); step 7 Ground reason per the table.

## Amendment 2 (2026-12-05, planner-high): tiles under light panels, reason hook
Cause (Studio batch2 FAIL 1a): `updateChrome` (UiController) calls `UiKit.setRailHidden(UiTheme.hudHiddenBy(…))`, true for every `UiTheme.Dialogs` id (Quests, Shop, Decor, Team, …) and for `managerOpen`; `actionTilesShown()` starts with `not railHidden`, so R1 never applied. No other path hides the tiles. Reason FAIL: `tapat` casts from the camera, not entered (no frames); fixed models (HQ) cover the lot centre, map ground blocks the other lot. `classify` is camera-free.
Decision: rail and pills still hide behind dialogs (A5); the tiles follow only base layer, R1 and the tray. A `hit` hook classifies a target part with no ray; `tapat` needs the entered camera.

Implementer changes:
1. `ModalCoordinator`: `actionTilesVisible(baseHidden: boolean, held: string?, computerOpen: boolean): boolean` -> `not baseHidden and tilesShown(held) and not computerOpen`.
2. `UiKit`: `local tilesBaseHidden = false`; `setRailHidden(hidden: boolean, tilesHidden: boolean?)` sets `railHidden = hidden`, `tilesBaseHidden = if tilesHidden == nil then hidden else tilesHidden`. `actionTilesShown()` -> `ModalCoordinator.actionTilesVisible(tilesBaseHidden, UiKit.heldModal(), computerOpen)`. PlotPicker unchanged.
3. `UiController.updateChrome`: `UiKit.setRailHidden(hide, UiKit.baseLayerOpen())`.
4. `LayoutMode`: `classify(current, part: Instance?)`, tapAt passes `result and result.Instance`. Move tapAt's tail (lastKind, Own select, else reason and render) into `showKind(current, kind, id)`. Hook `hit <t>`: needs `mode` (else NotOpen); part: placementId -> model's first BasePart, `lot` -> PrimaryPart, `fixed` -> the BasePart `targetPoint` uses, `other` -> nearest other PrimaryPart, `sky` -> nil; unknown -> BadTarget; Busy check as tapAt; `showKind(current, classify(current, part))`. `tapat` returns `{ok = false, errorCode = "CameraNotReady"}` unless `LayoutCamera.state() == "Overhead"`.

Tests (+1, 1568 -> 1569):
- `ModalCoordinator_Test` "light panels keep the tiles through the HUD hide (CM2-LAYOUT5 A2)" (requires UiTheme): for each Light id with a `UiTheme.Dialogs` entry, `hudHiddenBy(false, false, id)` true and `actionTilesVisible(false, id, false)` true; `actionTilesVisible(false, "LotManager", false)` true; `(true, nil, false)`, `(false, "Finder", false)`, `(false, nil, true)` false.
- run.luau LAYOUT5 block adds: UiController has `UiKit.setRailHidden(hide, UiKit.baseLayerOpen())`; UiKit has `ModalCoordinator.actionTilesVisible(tilesBaseHidden`, lacks `not railHidden and ModalCoordinator.tilesShown`; LayoutMode has `"CameraNotReady"`, `"hit "`.

Studio (replaces): step 1 unchanged (`tilesShown` true, ActionTiles visible under Quests, Shop, LotManager); the LayoutTile press is not `Hidden`; rail hidden as before. Step 5: `glow` = models in own `Decor` (92c: 2, A and machine). Step 7: `hit fixed/lot/other/sky/<A>` -> Fixed/Ground/Other/Outside/Own, reasons per table, `reasonError` true except Own; `tapat` only if `camera` "Overhead", else CameraNotReady = BLOCKED. Step 2 without a mouse: BLOCKED to the RC10 phone check.

## Amendment 3 (2026-12-05, planner-high): real-click fixes
Cause (@ 54d7cf3): prompt buttons take (c)/(d) clicks; the pad is no plot child; dialogs cover tiles.
- **D1** `ProximityPromptService.Enabled = false` while Layout or DecorPlace (any origin) holds. Not per prompt: four scripts rewrite `prompt.Enabled`; the flag has no other writer and keeps it (Tutorial reads it); a key set survives Move and double closes.
- **D3** Light dialogs move up (desktop also shrink) above the tile row; tiles on top would cover footers. Not LotManager (full screen). Offer: tier S CM2-OFFERFIX.

Steps:
1. `ModalCoordinator.promptsEnabled(holds: {[string]: boolean}): boolean` = `next(holds) == nil`.
2. `UiKit.holdPrompts(key: string, held: boolean)`: set/clear the key, then `ProximityPromptService.Enabled = ModalCoordinator.promptsEnabled(promptHolds)`; `UiKit.promptsEnabled()`.
3. `LayoutMode`: hold "Layout" right after `mode = current` (open), release right after `mode = nil`. State `promptsOn`.
4. `PlaceGhost.groundParts(plot): {BasePart}` = PrimaryPart + pad; `lotHit` includes it. **D2** `classify` own-plot: Ground if PrimaryPart, `part.Parent == plot` or in `groundParts` (fence, parking, HQ stay Fixed).
5. Hook target `pad`: part = pad, point 4 studs inside its back edge (`math.sign(pad.Z - primary.Z)`; none or 0 -> `NoPad`).
6. `UiTheme`: `DialogSpec.keepTiles: boolean?` on Team, Shop, Quests, Advent, Event, Decor, Music, Radio. `UiTheme.actionRowTop(m)` = `m.height - actionBottom - actionHeight - max(0, ceil((HitMin - actionHeight) / 2))`. `dialogLayout` with keepTiles: `limit = actionRowTop - festiveOutset - 4`, `minTop = margin + (plaque and plaqueOverhang or 0)`; if `y + h > limit`: `y = max(minTop, limit - h)`, desktop `h = max(0, min(h, limit - y))`, compact h kept.
7. `LayoutView.CONFIG`: GlowFillMin 0.2, GlowFillMax 0.75, GlowOutline 0.

Tests (1570 -> 1572 @ b5286ac): `ModalCoordinator_Test` "prompts follow the holds (A3)": `{}` true, keys false. `UiTheme_Test` "light dialogs clear the tiles (A3)": (1564,672,{rise 58,left 200,right 1564}), (1564,730), (1366,768) keepTiles frames end `<= actionRowTop - outset - 4`, `y >= margin+22`. "studio batch 1564x730": quests `(522,34,520,544)`, plaque top 12, gap 94; advent `(462,34,640,544)`, 12, 94. Glow pulse: 0 -> 0.475, 0.3 -> 0.2, 0.9 -> 0.75. run.luau LAYOUT5: UiKit `ModalCoordinator.promptsEnabled(`; LayoutMode `holdPrompts("Layout", true)`, `holdPrompts("Layout", false)`, `PlaceGhost.groundParts(`, `"NoPad"`.

Studio (real clicks; 92c expanded; player by decor A and the radio):
1. Open via tile -> `promptsOn` false, no prompt drawn; click A's `at` -> selected, `lastPress.processed` false.
2. Click the radio stand (screenshot point) -> Fixed, no RadioUI; `where pad` click -> Ground.
3. Move: `promptsOn` false through DecorPlace and back; Done -> true, E opens the radio. `reset` in layout -> true.
4. Quests, Shop, Decor open: panel bottom + 8 <= LayoutTile top; tile click opens layout. Pulse visible overhead. Smoke.

### A3 test ruling (2026-12-05, planner-high)
Cause: check 1599/1601 FAIL, both from D3 by design. Count fix: main @ b5286ac has 1599, so the target is **1599 -> 1601** (not 1570 -> 1572). Ruling: **(a) + (b)**. (c) rejected: without keepTiles the Advent footer stays under the tiles, the bug D3 fixes; the door shrink (81x69 -> 79x67) stays well above `MinTouch`.

1. `UiTheme_Test` "windows are centred (CM2-UICENTER)": keep the horizontal and margin checks for every window. Replace the vertical check with:
   - `math.abs(top - bottom) <= 8` passes as now (unmoved window);
   - else the window must be a D3 move: `spec.keepTiles == true`, `bottom > top`, and (`frame.y + frame.h == limit` or `frame.y == minTop`), and on desktop (`not m.compact`) also `frame.y + frame.h <= limit`;
   - `limit = UiTheme.actionRowTop(m) - UiTheme.festiveOutset(m) - 4`, `minTop = m.margin + (if spec.plaque then UiTheme.Festive.plaqueOverhang else 0)` (overhang counts on compact too, as step 6 says). The manager window keeps the plain vertical check. Messages: `what .. " vertical"` / `what .. " moved (A3)"`.
   - Verified against the worktree code with lune over all 18 `centreCases()`: 0 failures, 56 moved windows.
2. `UiTheme_Test` "Advent door grid inside the board (CM2-ADVART)": each size entry gets `board` and `grid` boxes; the non-compact block uses them instead of the literals (`expectBox(L.board, table.unpack(size.board))`, same for `grid`; drop the separate `L.board.w == 616` / `L.board.h == 404` lines, `expectBox` covers them). Values (computed from the new `dialogLayout` + `adventBoardLayout`):

| Size | cell | board | grid |
|---|---|---|---|
| 1565x730 | 81, 69 | 0, 4, 616, 404 | 39, 64, 538, 313 |
| 1564x672 topbar | **79, 67** | **6, 0, 603, 395** | **44, 59, 527, 305** |
| 1024x710 | 81, 69 | 0, 4, 616, 404 | 39, 64, 538, 313 |

   Compact entries unchanged (no board/grid pins). Also add inside the non-compact block: `expect.truthy(L.cellW >= 72 and L.cellH >= 60, size.name)` (desktop readable-door floor; compact keeps the `MinTouch` check). If a run yields other numbers, stop and report; do not re-pin.
3. No other test changes; the new test count stays +2 (A3 tests). Headless and the two LAYOUT5/DECORPLACE run.luau checks unchanged.
