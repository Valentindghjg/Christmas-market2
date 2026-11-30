# CM2-KID2 — HUD, rail, status sign and lot computer

Planner: `planner` (Opus 5.5). Pipeline: `cm2-task`.
Everything is decided; if something is missing, stop and report.

## Goal
Default screen: cash, day/time, one goal; the rail shows only Shop, Quests, Advent (when live) and Event (when live). The Lot Manager and the settings (Saves, My team, Find players, Music) open only at the lot computer in the own HQ. No More button, no Hide HUD.

## Source of truth
PRODUCT_SPEC "Kid-simple UI" rule 4 as amended 2026-11-30 ("lot computer"); DECISION_LOG 2026-11-30 "lot computer"; backlog CM2-KID2 (a)-(e).

## Implementer tier
Tier: M. Reason: client UI plus one world prompt in WorldService; no save, money, remote or protocol change (the order gate is client-only, see A2 decision D2).

## Skill checks
- gui: phone first; tray clear of rail and sign; targets ≥ 44x72; boxes from pure `UiTheme`; create once, toggle Visible/Parent.
- input: `UiKit.onActivated` only; world interaction = ProximityPrompt (E / tap), enabled per player locally (server `Enabled = false`), as `LikePrompt`.
- localization: new text = keys en + de; save names/usernames `AutoLocalize = false`.

## State of the work
Steps 1-5 and Amendment 1 (F1 rail inset, F2 `handlers`, F3 test; see the code) are implemented, uncommitted (956/956). Kept: Cash/Day chips, sign details/tap, `GoalSlot`, `onGoal`, F1-F3. Amendment 2 replaces the More tray and removes Hide HUD.

## Amendment 2 (2026-11-30): rail of four, lot computer
Decisions (planner):
- D1 Computer: every HQ model (art and fallback) gets an invisible `ComputerSpot` part at its `Computer` attachment (CM2-13a `requiredAttachments`) with a `ComputerPrompt`. Owner and teammates (player `PlotId` = prompt `PlotId`, `CompanyReady`) see it; visitors and players without a lot never do (enabled only locally). Using it opens the `ComputerTray` (pages Main: Lot Manager, Settings, Close; Settings: Saves, My team, Find players, Music, Back). Walking away (> `InteractDistance + 4`) closes the tray; an open Lot Manager stays open.
- D2 No server-side order gate in KID2: `Supplier.*` stays as today (cash, cart and rate checks unchanged); only the UI path moves. The Lot Manager employee (server), Studio hooks and the runner are untouched. A server reach check is follow-up `CM2-KID2b` (tier L, not in the launch order).
- D3 Before a lot (KID1 lot tap, picker closed) `SavesButton` stays on the rail (attribute `RailUntilReady`); with `CompanyReady` it moves to the computer. `JoinFriend` (LotTap, SavePicker) is unchanged.
- D4 Removed: `MoreButton`, Hide HUD (button, `U` key, `setHudHidden`/`isHudHidden`, `UiTheme.HudHideGuis`), the `M` key for the Lot Manager.
- D5 Tutorial step Order: tray closed → bar `tutorialComputer` + world arrow on `ComputerSpot`; tray open → target `ComputerTray/LotManagerButton`; Lot Manager open → today's supplier targets.

| # | File | Change |
|---|---|---|
| A | `UiTheme.lua` | Replace `RailFolded` by `UiTheme.ComputerPage: {[string]: string}` = LotManagerButton, ComputerSettingsButton, ComputerCloseButton → `"Main"`; SavesButton, TeamButton, FinderButton, MusicButton, ComputerBackButton → `"Settings"`. Delete `HudHideGuis`. Rename `moreTrayLayout(m, rail, more, count)` → `computerTrayLayout(m: Metrics, rail: Box, count: number): TrayLayout`, body unchanged except `wanted = rail.y`. |
| B | `UiKit.lua` rail | Delete `hudHidden`, `HIDE_HUD_BUTTON`, `moreButton` and its handler, the More marking in `applyRailActive`, the whole hide-HUD block (`hudGuiNames` … `isHudHidden`). Rename `moreTray`→`computerTray` (Name `"ComputerTray"`), `moreOpen`/`moreNotified`/`moreListeners` → `computer*`; API `UiKit.setComputerOpen(open: boolean)`, `UiKit.isComputerOpen(): boolean`, `UiKit.onComputerToggled(listener: (open: boolean) -> ()): () -> ()`. New `computerPage = "Main"`; every open/close change resets it to `"Main"`. `railStash` stays (Name `"ComputerStash"`). `makeRailButton(frame: GuiObject, …)`; drop its RailFolded block. `addRailButton`: if `UiTheme.ComputerPage[name]` → `onActivated(button, function() UiKit.setComputerOpen(false) end)`. `ensureRail` makes (into the tray, `Visible = true`, kept in local `computerNav`): `ComputerSettingsButton` (key `computerSettings`, order 20, icon `"settings"`) → page `"Settings"` + `applyRail()`; `ComputerCloseButton` (`computerClose`, 99, `"close"`) → `setComputerOpen(false)`; `ComputerBackButton` (`computerBack`, 99, nil) → page `"Main"` + `applyRail()`; and connects LocalPlayer `CompanyReady` change → not ready: `computerOpen = false`, page Main; then `applyRail()`. |
| B2 | `UiKit.applyRail` | For each of `railButtons` and `computerNav`: `page = UiTheme.ComputerPage[name]`; parent = Rail unless `page` and not (`CompanyReady ~= true` and attribute `RailUntilReady == true`); then parent = tray if `page == computerPage` else `railStash`. Lists as today (only `railButtons` in the Rail list). `railHidden` → close. Tray box = `computerTrayLayout(m, layout.rail, #visibleTray)`; `tray.Visible = computerOpen and not railHidden`; notify listeners on change. `pressRail`: Rail branch as today; tray branch needs `computerOpen and railButton.Visible`; else return. |
| C | `UiController.client.lua` | Delete `hideHudButton`, `setHudHidden`, `toggleHud`, the `InputBegan` handler (U, M) and now-unused requires; in `updateReady` delete the hide-HUD lines. Renames to the new API. `updateMiniCards`: `free` also needs `not UiKit.isComputerOpen()`; the toggled listener also calls `updateMiniCards()`. |
| D | `SavePicker.client.lua` | After `addRailButton("SavesButton", …)`: `savesButton:SetAttribute("RailUntilReady", true)`. |
| E | `WorldService.lua` | New local `addComputer(plot: Model, model: Model)` called in `buildHQ` before `return`: `anchor = model:FindFirstChild("Computer", true)`; `at = anchor.WorldPosition` if Attachment, else `model:GetPivot().Position + Vector3.new(0, 3, 0)`; `spot = part(model, "ComputerSpot", Vector3.new(1, 1, 1), at, paletteColor("SnowWhite"), Enum.Material.SmoothPlastic)` with Transparency 1, CanCollide/CanQuery/CanTouch false; `ProximityPrompt` Name `ComputerPrompt`, ActionText "Use computer", ObjectText "Lot computer", E, HoldDuration 0, `MaxActivationDistance = InteractDistance - 2`, RequiresLineOfSight false, `Enabled = false`, attributes `PromptKind = "Computer"`, `PlotId = plot.Name`. |
| F | `WorldLabels.client.lua` `localizePrompt` | `elseif kind == "Computer"`: ActionText `promptComputer`, ObjectText `promptComputerObject`, return. |
| G | new `src/client/LotComputer.client.lua` | Tracks prompts with `PromptKind == "Computer"` (workspace scan + `DescendantAdded`, weak set). `sync(prompt)`: `Enabled = CompanyReady == true and prompt PlotId == player PlotId`; re-sync all on `CompanyReady`/`PlotId` change. `PromptTriggered` (local player, kind Computer, Enabled): `UiKit.closeModals()`, `UiKit.setComputerOpen(true)`, remember `prompt.Parent`; a `task.spawn` loop every 0.5 s while open closes the tray when the root is missing or farther than `InteractDistance + 4` from that part. |
| H | `Tutorial.client.lua` | `lotManagerButton()` → `HudRailUI/ComputerTray/LotManagerButton`, nil unless `UiKit.isComputerOpen()`. New `computerSpot(plot)` = `plot:FindFirstChild("ComputerSpot", true)` (BasePart or nil). `stepHint("Order")` → open: `tutorialOrder`, nil; closed: `tutorialComputer`, `computerSpot(plot)`. Add `UiKit.onComputerToggled(function() refresh() end)`. |
| I | `Localization.lua` | Add (en / de): `computerSettings` "Settings" / "Einstellungen"; `computerClose` "Close" / "Schließen"; `computerBack` "Back" / "Zurück"; `promptComputer` "Use computer" / "Computer öffnen"; `promptComputerObject` "Lot computer" / "Lot-Computer"; `tutorialComputer` "Walk to your computer" / "Geh zu deinem Computer". Remove `moreButton`, `hudHideButton`, `hudShowButton`. |

## Amendment 3 (2026-11-30): panel backing, garland, daily on load
Owner requests: DECISION_LOG 2026-11-30. K6: hidden HintBar and highlight-only supplier target in the Lot Manager are pre-KID2 behaviour (HEAD `held == "LotManager"`); K6 corrected, no code change.

| # | File | Change |
|---|---|---|
| J | `UiTheme.lua` | `UiTheme.PanelGarland = { minWidth = 60, side = 4, outset = 8, outsetCompact = 4 }`; `UiTheme.panelGarlandBox(panel: Box, compact: boolean): Box?` = nil if `panel.w < minWidth` or `panel.h <= 0`, else `h = Festive.garlandHeight * (compact and Skin.compactDecor or 1)` (20 / 10), `box(panel.x + side, math.max(0, panel.y - (compact and outsetCompact or outset)), panel.w - 2*side, h)`. |
| K | `UiKit.lua` `ensureRail` | Before `Rail`: Frame `RailBacking` in HudRailUI styled like ComputerTray, ZIndex `skinTheme.z.frame` (-2; under `RailGarland` at z decor -1, rail 1, Sibling ZIndex), not Active/Interactable. After `ComputerTray`: two ImageLabels `RailGarland` (HudRailUI) and `Garland` (child of ComputerTray) styled like `UiKit.festive`'s `Garland` (tile, z decor, `garland_tile`, re-set on `UiSkins.onReady`). |
| K2 | `UiKit.applyRail` | `RailBacking` = rail box, Visible = `frame.Visible and #visible > 0`. `RailGarland` = `panelGarlandBox(layout.rail, m.compact)`, Visible = backing visible and box. Tray `Garland` = same box from `trayLayout.tray` made tray-relative; Visible = box ~= nil. |
| L | `QuestPanel.lua` `checkAutoOpen` | Delete the `NotClaimable` branch. Add after `NotReady`: `elseif type(player:GetAttribute("PlotId")) ~= "string" then autoOpenState = "NoLot"`. In the `CompanyReady` handler: when `CompanyReady ~= true` set `autoOpened = false` (one auto-open per save load). Other gates stay. No server or claim change. |

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| UiTheme_Test | "folds…More tray" → "puts the computer buttons on their pages" | `ComputerPage` = the 8 names with their pages; MATRIX + 666x354, 665x296, count 1..5 of `computerTrayLayout(m, hudLayout(m,4).rail, count)`: tray in screen, clear of sign and rail, buttons inside and apart, ≥ 44x72; count 0 → zero tray |
| UiTheme_Test | "HudHideGuis lists unique names…" | delete |
| UiTheme_Test | sign details, F3 cases | unchanged |
| Localization_Test | word limits | ≤ 3 list: drop `moreButton`, `hudShowButton`; add `computer*`, `promptComputer*`; ≤ 6 list: add `tutorialComputer` |

| UiTheme_Test | new "places the panel garland" | MATRIX + 666x354: for `hudLayout(m,n).rail`, n = 1..4, and `computerTrayLayout` count 3 and 5: box y ≥ 0, x ≥ 0, x + w ≤ m.width, h = 20 or 10 (compact); w 59 → nil |

Fix any other test that names a removed key or function; no other behaviour changes.

## Playtest (Studio now: world wiring)
Smoke + K1-K7; presses `LocalPlayer.StudioUiHook:Invoke("press", path)` with paths under `LocalPlayer.PlayerGui`; skip the tutorial first except in K6.
- K1 Desktop: visible Rail = ShopButton, QuestsButton (+Advent/Event if live); none of LotManager, Saves, Team, Finder, Music, More, HideHud on screen; Hud: CashLabel, DayLabel, SaveStatus = save name; GoalSlot text set. Keys M and U do nothing. Screenshot.
- K2 Computer: own plot `StarterSalesTent/ComputerSpot/ComputerPrompt` Enabled on the client, a free plot's Enabled false. Teleport 4 studs from the spot, trigger the prompt (client `InputHoldBegin()`/`InputHoldEnd()` or key E) → `HudRailUI/ComputerTray` with LotManagerButton, ComputerSettingsButton, ComputerCloseButton. LotManagerButton → Lot Manager, tray hidden; close. Reopen → Settings → SavesButton, TeamButton, FinderButton, MusicButton, ComputerBackButton; TeamButton → team window; Back → Main; Close → hidden. Open, teleport 20 studs away → tray hidden within 1 s. `probe "HudRailUI"` 0 closed, Main, Settings. Screenshot.
- K3 Before a lot (hooks auto-start, so simulate): client `LocalPlayer:SetAttribute("CompanyReady", false)` → `HudRailUI/Rail/SavesButton` visible; set `true` again → SavesButton in the tray's Settings page (not on the rail).
- K4 (Amendment 1 retest): press `ChristmasMarketUI/Hud/SignTap` → ok, `SignDetails` with ReputationLabel, LotStatusLabel, DetailStatus; GoalSlot hidden; both back after 7 s. GoalSlot → Quests.
- K5 HQ tiers: server `applyHQVisual(ownPlot, n)`, n = 1..4: one `ComputerSpot` each (record `HqArtMode`, attachment used or not), prompt Enabled again on the client; restore the level.
- K6 Tutorial: a save at step Order: HintBar "Walk to your computer" and the world arrow on ComputerSpot; tray open → arrow on `ComputerTray/LotManagerButton`; Lot Manager open (pre-KID2 behaviour) → HintBar hidden, screen arrow hidden, world arrow off, `TutorialHighlight` Visible over `Tab_Supplier` or `AddRecommended`/`OrderTrees`.
- K7 Phone: skill `rbx-device-simulator-lua`, preset "CM2 Phone 666x374" (setters in Edit mode only), Play; K1, K2 readings; `probe "HudRailUI"` and `probe ""` 0 with tray closed, Main, Settings and details open; rail readings for UIPOLISH "rail cap x = tile x"; screenshots. 667x317, 1024x710 if presets exist, else BLOCKED.
- Queue: K7 PASS → reviewer drops the 666x374 parts of the RAILSKIN and UIPOLISH queue entries and updates the index queue line. SavePicker `TitlePlaque/PlaqueText` fit stays follow-up `CM2-KID2a`.

### Retest after Amendment 3 (smoke + these only)
- R1 K3 and K6 as corrected above; K1 keys M/U (press both, nothing opens).
- R2 Desktop, tray open: `RailBacking` = rail box, `RailGarland`, `ComputerTray/Garland` Visible; screenshot.
- R3 Phone 666x374 (K7 route): same, garland h 10; `probe "HudRailUI"` and `probe ""` 0 problems with tray closed, Main, Settings; one screenshot.
- R4 Daily: tutorial skipped, rejoin → Quests open, `AutoOpenState` "Opened" even with `DailyClaimable` false; tutorial active → "Tutorial", shut; R1 toggle reopens once.
- R5 Note: K2 Team Close needed two presses; `TeamPanel.client.lua` is untouched here. Press once and record; if it repeats, reviewer files `CM2-KID2c` (S), not blocking.

## Acceptance
- `lune run tools/check.luau` PASS; tests 956/956 (956 − 1 + 1); if the base differs, base.
- (a) default HUD = cash, day/time, goal slot; rail = Shop, Quests, Advent/Event when live; (b) Lot Manager and settings only at the own lot computer, each ≤ 2 taps after the prompt, visitors get no prompt, Saves on the rail before a lot; (c) sign = company, details on tap; (d) word test PASS, desktop + phone screenshots; (e) K7 probes 0 problems; (f) rail and tray share the light backing and the LED garland (desktop + phone); (g) the daily reward window opens once per save load in the own hub when no tutorial or window is open.

## Out of scope
Server order gate (`CM2-KID2b`); desk model (CM2-13D); closing the Lot Manager on walk-away; panel and tutorial text beyond `tutorialComputer` (KID3); new icons.
