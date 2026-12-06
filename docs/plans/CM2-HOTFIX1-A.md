# CM2-HOTFIX1-A — Click to place in layout mode, target-car marker, goal-card bar

`planner` 2026-12-06, urgent hotfix during the ad (owner go via the base chat; final split: A ships first, then CM2-HOTFIX1-B). Branch `wip/CM2-HOTFIX1-A` from `main` 1ae16bc4 (= live update 1); merge after Studio PASS. Client display and input only: no schema, server, remote or money change. Everything is decided; if something is missing, stop and report.

## Goal
(1) PC: a left-click or short right-click on the lot places a moved layout item. (2) While the player carries order tree #N, car #N is unmistakable (glow, bouncing arrow, gold "Deliver here" label, HUD line); other cars dim. (3) No stray grey bar on the goal card.

## Source of truth
Owner live findings 2026-12-06 (1), scope additions 4 and 5, base-chat rulings; backlog 54i; DECORPLACE arm/tap rules (`PlacePointer`).

## Implementer tier
Tier: M. Reason: input state across three place modes plus a client world-marker state; no save, money or remote change.

## Skill checks
- input: every new mouse handler filters `gameProcessedEvent` (a bar click never places); right-click places only as a tap; touch and gamepad paths unchanged; a press whose session ended is dropped.
- gui: the server still checks every place and every load; markers are display only; phone: nothing overflows, the HUD line avoids goal card, rail, thumbstick and jump.
- performance: one Highlight and one BillboardGui at most; no per-frame Instance creation; scan only in the existing 10 Hz declutter pass.
- localization: text only via `Localization.lua` keys, en + de, KID3 limits. luau: `--!strict`; clear per-press tables on InputEnded; restore every changed label property on clear.

## Files
| File | Change |
|---|---|
| `src/shared/PlacePointer.lua` | `mouseConfirm` |
| `src/client/BreakAreaMode.lua`, `DecorPlaceMode.lua` | mouse place |
| `src/shared/DeliverTarget.lua` (new) | pure helpers |
| `src/client/WorldLabels.client.lua` | marker state |
| `src/shared/UiTheme.lua` | `deliverLine`, `GoalBar` |
| `src/shared/GoalLadder.lua`, `src/client/UiController.client.lua` | goal bar rule |
| `src/shared/LabelDeclutter.lua` | `DeliverTarget` priority |
| `src/shared/Localization.lua` | 4 keys en + de |
| `tests/studio/Cases/` PlacePointer, DeliverTarget (new), GoalLadder, UiTheme `_Test.lua` | cases |

## Data and config
Pointer config unchanged (TapSeconds 0.3, TapPixels 12, ArmSeconds 0.3). Localization en / de:
`breakAreaHintClick` "Click to place" / "Klicken zum Platzieren"; `deliverHere` "#%d · Deliver here!" / "#%d · Hier abliefern!"; `deliverLine` "Bring tree #%d to car #%d" / "Bring Baum #%d zu Auto #%d"; `deliverArrowGlyph` "▼" / "▼".
`UiTheme.Deliver = { pulseHz = 1.2, bounceStuds = 0.6, arrowSize = 56, arrowLift = 4, labelScale = 1.3, dim = 0.55, lineH = 36, lineHCompact = 30, lineMaxW = 420, lineMaxWCompact = 300 }` (PROVISIONAL). `LabelDeclutter.Priority.DeliverTarget = 7`.

## Steps
**Part 1, mouse placing (first):**
1. `PlacePointer.mouseConfirm(button: "left" | "right", startedAt: number, now: number, heldSeconds: number, movedPixels: number): boolean` = `armed(startedAt, now) and (button == "left" or isTap(heldSeconds, movedPixels))`.
2. BreakAreaMode: `require` PlacePointer; Session `startedAt = os.clock()` in `start`; `mouseStarts: { [InputObject]: { at: number, position: Vector3 } }`. Local `clickPlace(current)`: return if `done`/`inFlight`; ray from `GetMouseLocation()` via `ViewportPointToRay`; `hit = raycastLot`; if hit, `pointer = toLotFrame`; `render`; `place()`. InputBegan (after its guard): `MouseButton1` → if `mouseConfirm("left", startedAt, os.clock(), 0, 0)` then `clickPlace`; `MouseButton2` → record. InputEnded, before the Touch return: `MouseButton2` take/clear; return if processed/nil/`session ~= current`/`done`; if `mouseConfirm("right", …held, moved)` then `clickPlace`. `render` valid text: gamepad as today; `PreferredInput == Touch` → `breakAreaHint`; else `breakAreaHintClick`.
3. DecorPlaceMode (`startMove`: decor + Cocoa Machine; `startHqMove`: HQ group; crate placing): move the `MouseButton1` body unchanged into `clickAt(current)`; `MouseButton2` recorded on InputBegan; on InputEnded (before the Touch return; same guards plus `inFlight` and focused TextBox) `PlacePointer.isTap(held, moved)` → `clickAt(current)`. Hint stays `decorGoodSpotClick`.
4. LayoutMode unchanged; confirm `grep -n "startMove\|startHqMove\|BreakAreaMode.start" src/client` lists only these three callers, else stop.

**Part 2, target car (scope addition 5):**
5. `DeliverTarget` (shared, pure): `orderOf(value: unknown): number?` (positive integer or nil); `pulse(t: number): number` = `0.55 + 0.25 * math.sin(2π · pulseHz · t)`; `bounce(t: number): number` = `bounceStuds * math.sin(2π · pulseHz · t)`.
6. WorldLabels: `target = DeliverTarget.orderOf(LocalPlayer.Character.CarriedTree:GetAttribute("OrderNumber"))` (own carried tree only; staff use `NpcCarriedTree`, ignored). Own plot = `ChristmasMarketWorld.Plots[player PlotId]` (as `LayoutMode.plotModel`). In the existing 10 Hz declutter pass, for each tracked gui whose `Text` has `LabelKind == "CarNumber"` and lies in the own plot: if target and its `OrderNumber == target` → emphasise (Text `deliverHere`, BackgroundColor3 Gold, TextSize ×`labelScale`, gui Size ×`labelScale`, `AlwaysOnTop = true`, attribute `DeliverTarget = true`); elseif target → dim (TextTransparency and BackgroundTransparency `dim`); else restore (store originals in a weak table on first change; `localizeLabel` text back). `LabelDeclutter.priorityFor` returns `Priority.DeliverTarget` when the label has `DeliverTarget`.
7. On the target car model (ancestor Model of the label's adornee): one `Highlight` `DeliverGlow` (FillColor Gold, OutlineColor Valid, DepthMode AlwaysOnTop) and one BillboardGui `DeliverArrow` (AlwaysOnTop, `arrowSize` px, TextLabel `deliverArrowGlyph`, Gold, offset above the CarNumber label by `arrowLift`). RenderStepped: `FillTransparency = pulse(t)`, arrow offset `+ bounce(t)`. Destroyed when the target changes or clears.
8. HUD line: a TextLabel `DeliverLine` in the notifications gui, text `deliverLine` (N, N), card look like the toast, box `UiTheme.deliverLine(m): Box` = width `min(lineMaxW, m.width - 2·hudSide(m))` (compact `min(…, lineMaxWCompact)`), height `lineH`/`lineHCompact`, centred, y = bottom of `hudLayout(m, 4).toast` + 8. Hidden while the tutorial runs (`TutorialStep` not "Done"/"Skipped").
9. Clear everything when CarriedTree is removed (drop, delivery, cancel), on CharacterRemoving and when the target car's label leaves. No off-screen edge arrow (out of scope).

**Part 3, goal bar (scope addition 4):** cause (code reading, confirm in H8): `computeGoal` shows `GoalBar` for every ladder goal, also complete ("Collect $X!") and one-step goals (HireStaff, LotExpansion, ParkingTier, HqLevel), as a full-width `ListWell` strip 5 px above the edge on the `card_lip` frame.
10. `GoalLadder.showsBar(view: View): boolean` = `view.complete ~= true and view.target - view.base > 1`; `computeGoal` shows the bar only then (else hidden, `PaddingBottom` 0).
11. `UiTheme.GoalBar = { height = 6, bottom = 10, right = 16, textLeft = 44 }`; track `Colors.Sand` with a `UIStroke` (1 px, DarkText, Transparency 0.6); fill unchanged.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| PlacePointer_Test | `mouseConfirm` | left before/after ArmSeconds false/true; right (0.1 s, 5 px) true, (0.3 s, 0) false, (0.1 s, 12 px) false, inside arm window false |
| DeliverTarget_Test | `orderOf, pulse, bounce` | 3 → 3; 0, -1, 2.5, "3", nil → nil; pulse in [0.3, 0.8]; bounce in ±0.6 |
| GoalLadder_Test | `showsBar` | SellTrees 5/15 true; complete false; HireStaff 0/1 false; ParkingTier base 1 target 2 false |
| UiTheme_Test | `deliver line and goal bar fit` | every MATRIX size: `deliverLine` inside the screen, no overlap with `toast` or rail; goal bar gap to card bottom `>= Skin.lip + 4`, `toast.h - goalTextBottom() >= 20` |
Expected: baseline on `main` + 4.

## Playtest (Studio; real mouse; desktop >= 1280 wide, phone 666x374)
Smoke run first. H1 Layout → break area → Move → left-click a green spot → placed, layout reopens, hint "Click to place". H2 short right-click → placed; right-drag (> 12 px) never places. H3 H1+H2 for a decoration, the Cocoa Machine and the HQ group. H4 red spot → not placed, reason; Cancel → nothing. H5 Enter places; touch tap-then-Place and gamepad R2 unchanged.
H6 With 3 cars waiting, pick up order #N: car #N glows and pulses, arrow bounces above it, label "#N · Deliver here!" gold and larger, other car labels dimmed, HUD line "Bring tree #N to car #N" (desktop + phone screenshots). H7 Deliver, drop and cancel: everything clears; a staff carry shows nothing; the wrong car still answers `wrongCar`.
H8 Before the fix: goal card of a complete goal and of HireStaff: record kind, have/base/target, GoalBar size and colour; after: no bar there; SellTrees in progress shows the styled bar inside the frame (desktop + phone).

## Acceptance
- `lune run tools/check.luau` CHECK PASS (baseline + 4); console no errors.
- H1-H8 PASS with screenshots; touch and gamepad flows unchanged; no server, remote or save change.

## Out of scope
CM2-HOTFIX1-B (VIP window, buttons, Lot Manager tabs, electric netting); off-screen edge arrow; tree StockingMode.

## Amendment 1 (2026-12-06, implementer questions after steps 1-11)
**A1 Winter text.** Option (a): add `deliverLine = "Bring item #%d to car #%d",` to the Winter `en` override table in `src/shared/LocalizationWinter.lua` (alphabetical, next to `promptCarry`); no Allowlist change. German stays as planned. Files: add `src/shared/LocalizationWinter.lua` (1 line). LocalizationWinter_Test must pass unchanged.

**A2 Target label width (H6 overflow).** Replace the plain width ×`labelScale` in `emphasiseLabel`:
- `UiTheme.Deliver` gains `labelPad = 10, labelMaxW = 300, labelMinText = 12, charW = 0.6`.
- New pure `DeliverTarget.labelWidth(text: string, textSize: number, baseW: number): number` = `math.clamp(math.ceil(utf8.len(text) * textSize * charW) + 2 * labelPad, math.floor(baseW * labelScale + 0.5), labelMaxW)` (reads `UiTheme.Deliver`).
- `emphasiseLabel`: scaled size `s = floor(textSize × labelScale + 0.5)` (21); `gui.Size = fromOffset(labelWidth(label.Text, s, original.size.X.Offset), floor(h × labelScale + 0.5))`; `label.TextScaled = true` plus one child `UITextSizeConstraint` named `DeliverTextSize` (`MaxTextSize = s`, `MinTextSize = labelMinText`), so text shrinks instead of clipping when the clamp hits. `resetLabel`/`restoreLabel`: `TextScaled = false`, destroy `DeliverTextSize`, restore size and TextSize as before.
- Test (adds to DeliverTarget_Test, no new test count): `labelWidth("#12 · Deliver here!", 21, 130) >= 19*21*0.6`; `labelWidth("#12 · Hier abliefern!", 21, 130) >= 21*21*0.6` and `<= 300`; `labelWidth("#1", 21, 130) == 169`; 40-char text → 300.
- H6 adds: en and de label fully readable, no clipping, for a two-digit order.

**A3 Implementer decisions: all accepted.**
| Item | Decision |
|---|---|
| `EmployeesTab.lua:406` 4th `BreakAreaMode.start` caller | gets the same mouse placing; add file to Files; H3 also covers placing a break area from the Employees tab |
| `tests/headless/run.luau` registers DeliverTarget_Test | accepted; add to Files |
| UiTheme_Test goal-bar expectations 13 / >= 28 → 18 / >= 20 (GoalBar.bottom = 10) | accepted; the plan's `>= 20` rule stands |
| `priorityFor(kind, reserved, deliverTarget?)` optional 3rd arg | accepted |
| `clickAt()` without argument, guarded by `session == current` | accepted |
| Glow parented to the car Model, arrow adorned to the car body part | accepted |
| HUD `deliverLine` text size `TextSize.Body` | accepted |
Expected count unchanged: baseline + 4.

## Amendment 2 (2026-12-06, Studio H7 FAIL on b3b24568)
**Cause.** `labelOriginals` in `WorldLabels.client.lua` is a weak-keyed map (`__mode = "k"`, from step 6 "weak table"; planner error). Its keys are TextLabel proxies that nothing else in Lua holds (the pass re-fetches them via `gui:FindFirstChild("Text")`), so Roblox may collect the proxy while the label still exists and the entry vanishes. On a long carry (walk, net, walk) this happens; the next pass's `dimLabel` then re-captures the already dimmed label (0.55) as its "original", and the clear restores 0.55. The short respawn repro rarely lives through a GC cycle, so it looks fine.

**Fix (A3).**
1. `src/shared/DeliverTarget.lua` adds:
   - `DeliverTarget.newOriginals(): { [any]: any }` returns a plain `{}` (no metatable).
   - `DeliverTarget.restoreAll(store: { [any]: any }, restore: (any, any) -> ()): number`: first copies the keys to a list, then for each key sets `store[key] = nil` and calls `restore(key, original)`; returns the count.
2. `WorldLabels.client.lua`:
   - `local labelOriginals: { [TextLabel]: LabelOriginal } = DeliverTarget.newOriginals()` (drop `setmetatable` and `__mode`).
   - `clearDeliver`: replace the `for label in pairs(labelOriginals)` loop with `DeliverTarget.restoreAll(labelOriginals, resetLabel)`.
   - The per-pass loop `for label in pairs(labelOriginals) do if not touched[label] ...` stays (it calls `restoreLabel`, which removes the entry, so the map cannot grow; destroyed labels leave it on the next pass or the clear).
   - No other change; the other weak maps (UiKit, NettingFx, DecorPlaceMode) are out of scope.

**Test (DeliverTarget_Test, new case `originals survive GC and restoreAll restores every label`)**:
- `getmetatable(DeliverTarget.newOriginals()) == nil`.
- `store[{}] = { textTransparency = 0 }` (key held nowhere else, like a recycled proxy); `pcall(collectgarbage, "collect")` (Studio rejects it, Lune runs it); then the store still has 1 entry.
- Two fake labels `a`, `b` = `{ TextTransparency = 0.55 }` with originals `{ textTransparency = 0 }`; `restoreAll(store, function(l, o) l.TextTransparency = o.textTransparency end)` returns 2; both labels are back at 0; `next(store) == nil`.
- Before the fix, the GC step leaves 0 entries (that is the repro).

**Studio re-check of H7 (hidden, execute_luau in the client context)**: spawn 2 waiting cars A and B. Pick up B's tree and carry it at least 60 s (net it, walk around). Deliver to B, wait 1 s, then run:
```lua
local p = game:GetService("Players").LocalPlayer
local plot = workspace.ChristmasMarketWorld.Plots[p:GetAttribute("PlotId")]
for _, d in plot:GetDescendants() do
	if d:IsA("TextLabel") and d:GetAttribute("LabelKind") == "CarNumber" then
		print(d:GetAttribute("OrderNumber"), d.TextTransparency, d.BackgroundTransparency, d:GetAttribute("DeliverTarget"))
	end
end
```
PASS: every line shows `0  0.04  nil`. Repeat with 3 cars (deliver the middle one); rest of H7 unchanged.

## Amendment 3 (2026-12-06, Studio H7 FAIL on 04d5edcd)
**Cause.** Car labels are UiKit-skinned: the label's own `TextTransparency` is held at 1 and the visible text is the child `KitText`. UiKit's mirror (`UiKit.lua` ~486) moves only values `< 1` to the proxy. So `rememberLabel` records `textTransparency = 1`; `dimLabel` writes 0.55 (the mirror moves it to `KitText`); `resetLabel` writes 1, which fires nothing, so `KitText` stays at 0.55.

**Fix.** Record and write the visible text transparency.
1. `src/shared/DeliverTarget.lua` adds:
   - `DeliverTarget.textTransparency(label: any): number`: `local kit = label:FindFirstChild("KitText")`; if `kit ~= nil and kit:IsA("TextLabel")` return `kit.TextTransparency`, else `label.TextTransparency`.
   - `DeliverTarget.setTextTransparency(label: any, value: number)`: `label.TextTransparency = value` (the mirror syncs `wantedText`); then the same `KitText` lookup and, if found, `kit.TextTransparency = value`.
2. `WorldLabels.client.lua`:
   - `rememberLabel`: `textTransparency = DeliverTarget.textTransparency(label)`.
   - `resetLabel`, `emphasiseLabel`: `label.TextTransparency = original.textTransparency` becomes `DeliverTarget.setTextTransparency(label, original.textTransparency)`.
   - `dimLabel`: `label.TextTransparency = DELIVER.dim` becomes `DeliverTarget.setTextTransparency(label, DELIVER.dim)`.

**Test (DeliverTarget_Test, new case `skinned label restores KitText`)**. Fakes:
```lua
local kit = { TextTransparency = 0, IsA = function(_, c) return c == "TextLabel" end }
local skinned = { TextTransparency = 1, FindFirstChild = function(_, n) return if n == "KitText" then kit else nil end }
local plain = { TextTransparency = 0, FindFirstChild = function() return nil end }
```
- `DeliverTarget.textTransparency(skinned) == 0`; `DeliverTarget.textTransparency(plain) == 0`.
- Store `{ [skinned] = { textTransparency = textTransparency(skinned) }, [plain] = { textTransparency = textTransparency(plain) } }`; `setTextTransparency(skinned, 0.55)`, `setTextTransparency(plain, 0.55)`; assert `kit.TextTransparency == 0.55`.
- `restoreAll(store, function(l, o) DeliverTarget.setTextTransparency(l, o.textTransparency) end)` returns 2; `kit.TextTransparency == 0`, `plain.TextTransparency == 0`.

**Studio re-check of H7 (hidden, client context)**. 3 waiting cars; carry the middle car's tree >= 60 s (net it, walk); deliver; wait 1 s; run:
```lua
local p = game:GetService("Players").LocalPlayer
local plot = workspace.ChristmasMarketWorld.Plots[p:GetAttribute("PlotId")]
for _, d in plot:GetDescendants() do
	if d:IsA("TextLabel") and d:GetAttribute("LabelKind") == "CarNumber" then
		local kit = d:FindFirstChild("KitText")
		print(d:GetAttribute("OrderNumber"), kit and kit.TextTransparency, d.BackgroundTransparency, d:GetAttribute("DeliverTarget"))
	end
end
```
PASS: every remaining car prints `0  0.04  nil` (unskinned: `kit` nil, check `d.TextTransparency == 0`). This snippet replaces Amendment 2's.
