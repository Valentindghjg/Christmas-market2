# CM2-NOLAYOUT — Remove the Layout action tile

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
No "Layout" tile at the bottom centre on any device. Key L stays an invisible desktop shortcut. At tutorial step Stock the hint, the world arrow and the ground trail lead to the bay. Once the player stands in reach of the bay's Stock prompt, the hint says to press it.

## Source of truth
- DECISION_LOG 2026-12-02 "owner: remove the "Layout" action tile (CM2-NOLAYOUT)" (OWNER DECIDED; key L and the tutorial route are planner rulings).
- Backlog entry CM2-NOLAYOUT (a)-(c); screenshot `docs/art/owner-feedback/2026-12-02/05_*`.
- Onboarding: plans CM2-ONB3 (Stock -> Checkout -> Order, step 85) and CM2-ONB3B (trail, Amendment 1).

## Implementer tier
Tier: M. Reason: the change spans the client tutorial state (Stock hint, world arrow and trail routing) and the onboarding core loop. It touches no save data, money, remotes or inventory.

## Skill checks
- roblox-input: key L keeps the `processed` filter and the `GetFocusedTextBox()` guard. No new binding and no touch button.
- roblox-gui: nothing new on screen. The empty `ActionTiles` frame stays transparent and `Interactable = false`. `probe ""` must report 0.
- roblox-localization: new player text goes only through `Localization.lua` keys, EN and DE. No dead keys remain (`layoutTile` and `tutorialLayoutTile` are removed).
- roblox-luau-core: `--!strict` stays. Remove the polling loop with the tile. No new loops or connections; the tutorial's existing 0.25 s refresh covers the distance check.
- roblox-collaboration-mode: owner decision is final. Do not re-raise it.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/client/StockingMode.client.lua` | Change | remove the tile and its 1 s loop; key L starts stocking |
| `src/client/Tutorial.client.lua` | Change | remove the tile target; Stock hint near the bay |
| `src/shared/Localization.lua` | Change | remove `layoutTile`, `tutorialLayoutTile`; add `tutorialStockPrompt` (EN, DE) |
| `tests/studio/Cases/Localization_Test.lua` | Change | key list plus a new "no Layout keys" test |
| `tests/headless/run.luau` | Change | one inline source check |

Untouched on purpose: `UiKit.addActionTile`, the `ActionTiles` frame and `TapAreas` (kept for CM2-ADVTILE; zero tiles means an empty frame), and the `layout` icon in `UiTheme` (`art_tile_layout`; `UiTheme_Test` line ~1525 keeps testing it). The StockingUI Rotate `KeyCap` from CM2-PLACEBAR is a different control and is not affected.

## Data and config
No config, schema or remote changes.

Localization:

| Key | EN | DE |
|---|---|---|
| `tutorialStockPrompt` (new, replaces `tutorialLayoutTile` in place, lines ~479/~1098) | `Press Stock at the bay` | `Drück am Platz auf Einräumen` |
| `tutorialLayoutTile` | delete | delete |
| `layoutTile` (lines ~450/~1069) | delete | delete |

## Steps
1. **StockingMode.client.lua** (from the `-- CM2-UIREF-HUD: the Layout tile` comment to the end of the file):
   - Delete the `local layoutTile = UiKit.addActionTile(...)` line, `UiKit.onActivated(layoutTile, startFromTile)` and the whole `task.spawn(function() while true do ... end end)` loop.
   - Change the comment to `-- CM2-NOLAYOUT: no visible tile (owner 2026-12-02); key L starts stocking at the lowest own bay with trees.`
   - Keep `firstStockPrompt()` unchanged.
   - Rename `startFromTile` to `startFromKey` with this body:
     ```lua
     if session ~= nil or UiKit.heldModal() ~= nil then return end
     if player:GetAttribute("CompanyReady") ~= true or type(player:GetAttribute("PlotId")) ~= "string" then return end
     local prompt = firstStockPrompt()
     if prompt then task.defer(start, prompt) end
     ```
     This keeps parity with the old `Visible`/`HasTrees` guard: no prompt means no trees.
   - The `InputBegan` handler stays as it is but calls `startFromKey()`.
2. **Tutorial.client.lua**:
   - Delete `local function layoutTile()` and its comment (lines 160-169).
   - Add this helper after `promptEnabled`:
     ```lua
     -- CM2-NOLAYOUT: the character stands within reach of the bay's Stock prompt.
     local function nearStockPrompt(bay: BasePart): boolean
     	local character = player.Character
     	local root = character and character:FindFirstChild("HumanoidRootPart")
     	local prompt = bay:FindFirstChild("StockBay")
     	if not (root and root:IsA("BasePart") and prompt and prompt:IsA("ProximityPrompt")) then
     		return false
     	end
     	return (root.Position - bay.Position).Magnitude <= prompt.MaxActivationDistance
     end
     ```
   - In `stepHint`, the Stock branch with trees returns `localized(if nearStockPrompt(withTrees) then "tutorialStockPrompt" else "tutorialStock"), withTrees`.
   - In `refresh`, the final `else` branch becomes only `showBar(text, true)`, `setGuiTarget(if step == "Order" then lotManagerButton() else nil, step == "Order")` and `setWorldTarget(worldTarget)`. The `tile` variable and the `tutorialLayoutTile` branch go.
   - Result: Stock without a modal shows the world arrow and the trail on `Bay_n` (the ONB3B route).
   - Add to the header comment: `CM2-NOLAYOUT: Stock points at the bay and its Stock prompt (no HUD tile).`
3. **Localization.lua**: apply the table above in both `en` and `de`.
4. **Tests**: see below. Grep `src/` and `tests/` for `LayoutTile`, `layoutTile` and `tutorialLayoutTile`. The only hits allowed are the new negative assertions.
5. **PROGRESS.md**: add an entry with the check count and the Studio result. The queue edits below are done by the reviewer.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `Localization_Test.lua` | `has every tutorial key in English and German` (existing) | add `"tutorialStockPrompt"` to `keys` |
| `Localization_Test.lua` | `has no Layout tile keys (CM2-NOLAYOUT)` (new) | `en`/`de` `layoutTile` and `tutorialLayoutTile` are `nil`; `Localization.get("en","tutorialStockPrompt") == "Press Stock at the bay"`; DE equals `"Drück am Platz auf Einräumen"` |
| `tests/headless/run.luau` (inline block after the CM2-47 Notify check, same `total += 1` / pcall / `[PASS]` / `[FAIL]` pattern) | `client > no Layout tile, key L kept (CM2-NOLAYOUT)` | `StockingMode.client.lua` source: no `LayoutTile`, no `addActionTile`; contains `input.KeyCode ~= Enum.KeyCode.L` and `startFromKey()` and `firstStockPrompt()`. `Tutorial.client.lua` source: no `LayoutTile`; contains `"tutorialStockPrompt"` and `nearStockPrompt(` |

## Playtest (Studio, via playtester) — now (onboarding, step 85)
Studio in Edit mode with Rojo synced. Compare changed Source sizes with the files on disk, then restart Play.
1. `runPlaytest {mode="smoke", only={"85"}}` → smoke plus 85 PASS.
2. Use a ready save with starter trees in a bay and run `tutorialSet "Stock"`. Close any Quest panel or held modal first (ONB3B Amendment 1).
   - `PlayerGui.HudRailUI.ActionTiles` has no `LayoutTile` child and `TapAreas` has no `LayoutTileTap`.
   - `Invoke("trail","")` gives `enabled` true, target `Bay_n`, `worldArrow` true.
   - `TutorialUI.HintBar.HintText.Text == "Walk to the bay"` while the character is more than 20 studs from that bay (the prompt reaches 14 studs: `InteractDistance` 16 - 2).
   - `probe ""` reports 0.
3. Set the character's `HumanoidRootPart.CFrame` to the bay position + (0, 3, 0). Within 1 s, `HintText.Text == "Press Stock at the bay"`.
   - Trigger the prompt: press E with MCP keyboard input, or fire `ProximityPromptService` through the existing hook. `StockingUI` opens and the hint reads `Place the tree`.
   - Close the placement without placing anything.
4. Press key L (MCP keyboard input) away from the bay → `StockingUI` opens on the lowest bay with trees. Close it.
   - If MCP gives no keyboard input, steps 3-4 are BLOCKED (name the gap), not FAIL.
5. Screenshots: desktop (PC-22) and phone 844x390 / 667x317 (PC-14) go to "Studio-Test ausstehend".

## Acceptance
- Checks: `lune run tools/check.luau` PASS with `1087/1087` (baseline 1085 + 2). `lune run tests/tools/ui_scan.luau` reports 0 hits.
- (a) No device creates a `LayoutTile`. Key L still starts placing at the first bay with trees (headless source check, Studio step 4).
- (b) Stock points at the bay and its prompt. `tutorialStockPrompt` replaces `tutorialLayoutTile` in EN and DE, and no dead key remains. ONB3/ONB3B onboarding and step 85 PASS.
- (c) Studio steps 1-3 PASS now. Screenshots are queued.

## Queue changes for the reviewer ("Studio-Test ausstehend")
- **CM2-UIHALF**: drop the `LayoutTile` readings (desktop sizes, `KeyCap` 22x22, phone `LayoutTile` 44x33 / "no KeyCap"), the `LayoutTileTap` press and "tutorial arrow at step Stock". The rail, tiles, `Hud`, `ShopButtonTap` and `probe` readings stay.
- **CM2-UIREF-HUD**: (4) "tutorial arrow on the Layout tile" is obsolete. (3) the L key is covered by this plan's step 4, so drop it after this playtest passes. (1) and (2) stay.
- **CM2-ONB3B**: plan step 2a (tile target, trail off) is obsolete and replaced by this plan's step 2. The arriving-bay trail, the Cash sound, the screenshots and the phone readings stay.
- **CM2-PLACEBAR** (StockingUI Rotate `KeyCap`) and **CM2-PCMENU** (arrow on `LotManagerButton`) are not affected.

## Out of scope
Removing `UiKit.addActionTile` or the `layout` icon art. Any new visible control. Any change to the server tutorial steps, the prompt's text or its `MaxActivationDistance`. CM2-PLACEICONS.
