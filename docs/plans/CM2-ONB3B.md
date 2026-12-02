# CM2-ONB3B — Ground trail and big first sale

Planner `planner`; implementer `implementer-high`; `playtester`; `reviewer`; `cm2-task`.
Rule: all decided; if something is missing, stop and report.

## Goal
A tutorial trail leads to the current world target; a save's first sale plays coins, ka-ching, rolling cash and confetti once.

## Source of truth
Backlog `CM2-ONB3B` (a)-(c) and the 0e rules; DECISION_LOG 2026-11-29 onboarding ideas 3, 4; `CM2-ONB3.md` + Amendment 1; CM2-G18 `Effects` key `Cash` (ID from CM2-G18S).

## Implementer tier
Tier: M. Reason: client visuals across Tutorial, HUD and a server milestone signal; no save field, money, grant or remote change.

## Skill checks
- roblox-security: only the server decides "first sale" (state diff); no new remote, action or payload.
- roblox-data: no schema change; once per save = persisted `sales` going 0 → ≥1.
- roblox-gui: overlay non-interactive, no text, no `UIStroke`, clipped; cash keeps `hudCash`; `probe` 0.
- roblox-localization: no new player text or keys.
- roblox-performance: fixed piece counts, each destroyed after its tween; RenderStepped only while rolling; one reused Beam.
- roblox-luau-patterns: connections cleaned up; `setTarget` idempotent; respawn safe; streamed-out target = nil.
- Colours only via `UiKit.Colors`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/server/Services/CompanyMilestones.lua` | Change | step 1 |
| `src/server/main.server.lua` | Change | step 2 |
| `src/shared/UiTheme.lua` | Change | step 3 |
| `src/client/TutorialTrail.lua` | New | step 4 |
| `src/client/Tutorial.client.lua` | Change | step 5 |
| `src/client/FirstSaleBurst.lua` | New | step 6 |
| `src/client/UiController.client.lua` | Change | step 7 |
| `src/client/UiKit.lua` | Change | step 8 |
| `tests/studio/Cases/CompanyMilestones_Test.lua`, `UiTheme_Test.lua` | Change | new cases |
| `tests/studio/Playtest/Steps/Onboarding.lua` | Change | step 9 |
| `docs/TEST_PLAN.md` | Change | bullet after UI skins: hook actions `trail`, `firstsale` and returns |

## Data and config
```lua
UiTheme.TutorialTrail = { -- CM2-ONB3B, PROVISIONAL
	width = 1.2, lift = 0.3, transparency = 0.35, lightEmission = 1, segments = 10, colorName = "Primary",
}
UiTheme.FirstSaleBurst = { -- CM2-ONB3B, PROVISIONAL
	coins = 12, coinSize = 18, coinColorName = "Primary", spreadMin = 120, spreadMax = 220,
	spreadSeconds = 0.35, flySeconds = 0.6,
	confetti = 30, confettiSize = { 8, 14 }, confettiSeconds = 1.6,
	confettiColorNames = { "Red", "Primary", "Valid", "Cream", "Pine" },
	rollSeconds = 1.2, zIndex = 50,
}
```
Server-set player attributes: `FirstSaleAmount` (cash gained in the sale's section, ≥ 0), then `FirstSaleAt` (`workspace:GetServerTimeNow()`, the trigger).

## Steps
1. **CompanyMilestones.lua**
   - `mark` returns `{ sales, cash, last }`; `cash = state.cash` if number else 0. Update the type in `mark`, `diff` and `_syncMilestones`. `diff` unchanged.
   - `CompanyMilestones.firstSale(before, state): number?` = when `before.sales == 0` and `state.sales` is a number `> 0`: `math.max(0, math.floor(cashNow - before.cash))` (`cashNow` = `state.cash` or 0); else `nil`.
   - In `install`: `CompanyStateService:setFirstSaleHandler(handler: (companyId: string, amount: number) -> ())` stores `self._firstSaleChanged`.
   - `_syncMilestones`: keep `self._sessions[companyId] ~= session → return`; run the milestone loop only if `_milestoneChanged ~= nil`; then if `_firstSaleChanged ~= nil` and `firstSale(before, session.state)` is non-nil: `pcall(handler, companyId, amount)`, warn on error `"[ChristmasMarket2] first sale notify failed for %s: %s"`.
2. **main.server.lua**, after the milestone handler: `companies:setFirstSaleHandler(function(companyId, amount)` for each `saveSlots:playersOn(companyId)` player: `SetAttribute("FirstSaleAmount", amount)` then `SetAttribute("FirstSaleAt", workspace:GetServerTimeNow())`.
3. **UiTheme**: the two tables above next to `TutorialBar`; `UiTheme.rolledValue(from: number, to: number, alpha: number): number` = `a = math.clamp(alpha, 0, 1)`, `e = 1 - (1 - a)^3`, `math.floor(from + (to - from) * e + 0.5)`.
4. **TutorialTrail.lua** (module, `--!strict`): API `TutorialTrail.setTarget(part: BasePart?)`, `TutorialTrail.report(): { enabled: boolean, target: string? }`.
   - One `Beam` "TutorialTrail" parented to `HumanoidRootPart`, `Attachment0` = root attachment, `Attachment1` = target attachment; `FaceCamera = true`, `Width0 = Width1 = width`, `Segments = segments`, `CurveSize0/1 = 0`, `LightEmission`, `LightInfluence = 0`, `Color = ColorSequence.new(UiKit.Colors[colorName])`, `Transparency = NumberSequence.new(transparency)`, `Enabled = false`.
   - Root attachment "TutorialTrailFrom" in `HumanoidRootPart`, `Position = Vector3.new(0, -(root.Size.Y / 2 + humanoid.HipHeight) + lift, 0)`; re-created (with the Beam) on `player.CharacterAdded`, then `setTarget` re-applies the current target.
   - Target attachment "TutorialTrailTo", moved to the target part when it changes: `WorldPosition = Vector3.new(p.X, part.Position.Y - part.Size.Y / 2 + lift, p.Z)`.
   - `setTarget`: nil, `Parent == nil` or no character root → `Enabled = false` (attachment stays, destroyed with its part). Same part as now → only keep `Enabled = true`. `report.target` = part name.
5. **Tutorial.client.lua**: `setWorldTarget(part)` also calls `TutorialTrail.setTarget(part)`. `UiKit.setStudioAction("trail", function() return { ok = true, enabled, target, worldArrow = worldArrow.Enabled } end)`.
6. **FirstSaleBurst.lua** (module): `FirstSaleBurst.burst(gui: ScreenGui, cashPill: GuiObject)`, `FirstSaleBurst.roll(label: TextLabel, from: number, to: number, final: () -> number?)`, `isRolling(): boolean`, `cancel()` (disconnect roll, clear overlay), `pieceCount(): number`.
   - `burst`: overlay Frame "FirstSaleBurst" (created once in `gui`, full size, transparent, `ClipsDescendants = true`, `Active/Interactable = false`); `ClearAllChildren` first; `Effects.play("Cash")`; 12 round coins (UICorner scale 0.5) at (0.5, 0.55) tween out to a random point `spreadMin..spreadMax` px away (Quad Out, `spreadSeconds`), then to the cash pill centre (`AbsolutePosition + AbsoluteSize/2 - overlay.AbsolutePosition`, Quad In, `flySeconds`) then destroyed; 30 confetti rects from random x at y = 0 fall to the bottom, rotating ±360, over `confettiSeconds` (Linear), then destroyed. `ZIndex = zIndex`.
   - `roll`: stops a running roll; RenderStepped writes `UiKit.localizedFormat("hudCash", UiTheme.formatMoney(UiTheme.rolledValue(from, to, t / rollSeconds)))`; at the end disconnects and writes `final()` (if a number, else `to`) in the same format.
7. **UiController.client.lua**
   - `local pendingFirstSale: number? = nil`. `player:GetAttributeChangedSignal("FirstSaleAt")`: `amount = FirstSaleAmount` (number ≥ 0, else 0); `pendingFirstSale = amount`; `FirstSaleBurst.burst(gui, cashPill.frame)`; `task.spawn(refreshSummary)`.
   - `renderChips`: summary nil → `FirstSaleBurst.cancel()` and `pendingFirstSale = nil` first. Cash rise plays `Cash` only when `pendingFirstSale == nil`. Then if `pendingFirstSale ~= nil`: `FirstSaleBurst.roll(cashLabel, math.max(0, summary.cash - pendingFirstSale), summary.cash, function() return lastCash end)`, `pendingFirstSale = nil`. Write `cashLabel.Text` only when `not FirstSaleBurst.isRolling()`.
   - Studio action `firstsale` (arg = amount, default 25): burst + roll from `max(0, lastCash - amount)` to `lastCash`; `NoSave` without `lastCash`; returns `{ ok = true, rolling = isRolling(), pieces = pieceCount() }`.
8. **UiKit `studioHook`**: the `openmanager`/`usecomputer` branch also takes `trail` and `firstsale`.
9. **Step 85** (`Onboarding.lua`): `local player = Players:GetPlayerByUserId(R.userId)`; before step 5 `local atBefore = player:GetAttribute("FirstSaleAt")`; after `serveCounter`: `poll(2)` until `FirstSaleAt` is a number `~= atBefore`, check `FirstSaleAmount > 0`; after the rejoin in 7 check `FirstSaleAt` unchanged.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| CompanyMilestones_Test | firstSale reports only the first sale | sales 0→1, cash +40 → 40; 1→2 → nil; no change → nil; 0→1, cash −5 → 0 |
| CompanyMilestones_Test | the first-sale handler runs once per save | `{ _sessions = {} }` + `install`, only the first-sale handler set: first sync → one call `("c", 40)`; after a second sale still one; session not in `_sessions` → none |
| UiTheme_Test | rolledValue eases and clamps | (100, 140, 0) = 100; 1 → 140; 0.5 → 135; 2 → 140; −1 → 100 |

## Playtest (Studio, via playtester)
Compare changed Source sizes with disk; restart Play; hooks only.
1. `runPlaytest {mode="smoke", only={"55","85"}}`: all PASS incl. the new 85 checks.
Amendment 1 (2026-12-02, first playtest): Stock shows the HUD Layout tile, no world arrow, so no trail, while `LayoutTile` attribute `HasTrees` is true (`Tutorial.client.lua` refresh(), CM2-UIREF-HUD, unchanged). Before each check close any Quest panel or held modal (`user_mouse_input` on its `Footer.CloseButton`; it hides the overlay), then read `TutorialStep`, `CompanyReady`, `TutorialArrow`.
2a. `tutorialSet "Stock"` with `LayoutTile.HasTrees == true` → `Invoke("trail","")` `enabled` false, `worldArrow` false, guide target the tile; `probe` 0.
2b. `"Stock"` with `HasTrees` false (trees placed or stocked in a bay via Studio hooks, or `orderTrees` + `awaitDelivery` still arriving) → `enabled` true, target `Bay_n`, `worldArrow` true; `probe` 0. Report which hooks set the state. No hook gives `HasTrees` false → 2b BLOCKED (name the missing hook), not FAIL.
3. `"Checkout"` → `CounterBase`; `"Order"` → `ComputerSpot`; `"Done"` → disabled. Respawn (`Health = 0`) on `"Checkout"` → enabled; if 2b was reachable, respawn in the 2b state → enabled, `Bay_n`; then `"Done"`.
4. `Invoke("firstsale","25")` → `rolling`, `pieces >= 40`; `probe` at once 0; after 2 s `pieces == 0`, not rolling, `CashLabel` = server cash (as CM2-S2).
5. `SoundService.Effects.Cash` exists (CM2-G18S ID; missing → BLOCKED on G18S, not FAIL). Screenshots BLOCKED (PC-22); phone readings queued (PC-14).

## Acceptance
- Checks: `lune run tools/check.luau` CHECK PASS, tests = baseline + 3 (report both); `ui_scan.luau` no new hits.
- (a) Trail to bay, counter or computer spot exactly while the world arrow shows; follows the character, survives respawn, ends with Done/Skip; arrow and highlight unchanged.
- (b) First sale of a save sets the attributes once (not later sales, rejoins, old saves); coins, one `Cash`, roll, confetti.
- (c) `probe` 0 during trail and burst; Studio steps 1-4 PASS.

## Out of scope
New sound IDs (G18S), footprints/textures, trail in Stocking or Lot Manager, strings, saved fields, phone readings.
