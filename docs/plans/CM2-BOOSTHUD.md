# CM2-BOOSTHUD — HUD chip for an active Cash Rush

Base: main after CM2-HOTFIX2/3. All decided; if something is missing, stop and report.

## Goal
While Cash Rush runs on the active save, a chip under the HUD pills shows `art_boost_cash`, "x2 Cash" and a live countdown; gone at 0. Passes get no chip.

## Source of truth
Owner 2026-12-06: show each boost with icon, name and timer. Base chat: a look fix allowed under the freeze, no schema bump.
Timer today (unchanged): one per-save field `purchases.boosts.CashX2` (Purchases.lua:6). Shop (Purchases.lua:220-225), advent/quests (CompanyQuests.lua:105-108) and community (CommunityBoostService.lua:72-105) all add to it. The server subtracts 5 s every 5 s (main.server.lua:1425-1428, Purchases.lua:284-291), only in healthy loaded sessions (CompanyPurchases.lua:218-235): play time on that save only. The client sees it only in the shop (`shop.cashBoostSeconds`, CompanyPurchases.lua:32-37).

## Implementer tier
Tier: M. Reason: a timer display across server, shared and client; one read-only attribute, no money, remote or schema.

## Skill checks
- gui: mobile first; check every pair that can show together (sign details, docked tutorial, mini cards, toast, popups, action row).
- gui: shows server state only; not a button (`Active=false`, `Selectable=false`).
- gui: one countdown loop for the script's lifetime; change text only when the string changes.
- localization: name via key `boostChipCashX2` (en + de); the timer is a number, `AutoLocalize=false`.
- luau-core: guard NaN (`x ~= x`) and non-numbers; `if`-expressions where a value can be 0.
- security: the attribute is server-written and display-only; the server never reads it back.

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/BoostHud.lua | New | timed-boost list, format, countdown, visibility (pure) |
| src/shared/UiTheme.lua | Change | `BoostChip` tokens, `boostChipLayout`, `boostStripHeight`, `miniCardBoxes(…, chips?)` |
| src/server/main.server.lua | Change | mirror the seconds into the player attribute `CashRushLeft` |
| src/client/BoostChips.lua | New | chip instances, art, countdown |
| src/client/UiController.client.lua | Change | mount and place the chips |
| src/shared/Localization.lua | Change | `boostChipCashX2` en "x2 Cash", de "x2 Geld" |
| tests/studio/Cases/BoostHud_Test.lua | New | headless tests |
| tests/studio/Playtest/Steps/BoostHud.lua | New | step 114 |
| tests/studio/Playtest/RunPlaytest.lua | Change | add `"BoostHud", -- CM2-BOOSTHUD (step 114)` after `"Rebirth"` |

## Data and config
- Player attribute `CashRushLeft`: integer seconds, 0 without an active healthy save. No save field.
- `BoostHud.Timed = { { key = "CashX2", attribute = "CashRushLeft", product = "BoostCashX2", art = "art_boost_cash", icon = "timer", nameKey = "boostChipCashX2" } }` (frozen). Passes are never listed.
- `BoostHud.RefreshSeconds = 1`.
- `UiTheme.BoostChip = table.freeze({ height = 32, compactHeight = 24, gap = 4, pad = 3, compactPad = 2, timerW = 58, compactTimerW = 46, textRight = 10, compactTextRight = 6, textGap = 2, maxText = 15, compactMaxText = 12, minText = 9 })`. All values are PROVISIONAL.

## Steps
1. **BoostHud.lua** (requires ShopConfig only):
   - `formatLeft(seconds: number): string`: floor; ≤0/NaN → 0; <3600 → `"%02d:%02d"`, else `"%d:%02d:%02d"`.
   - `shownSeconds(left: any, elapsed: number, tick: number): number`: 0 unless `left` is a finite number > 0, else `max(0, floor(left) - clamp(floor(elapsed), 0, tick))` (at most one tick ahead).
   - `serverValue(seconds: any): number`: non-number/NaN → 0, else floor clamped to 0..BoostHardCapSeconds.
   - `visible(ctx: { hudVisible: boolean, detailsOpen: boolean, compact: boolean, heldModal: string?, tutorialStep: any }): boolean` = `hudVisible and not detailsOpen and not (compact and heldModal == "Stocking" and tutorialActive)`. Here `tutorialActive` = `type(step) == "string" and step ~= "Done" and step ~= "Skipped"` (phone tutorial bar docks into the slot while Stocking, Tutorial.client.lua:512).
2. **UiTheme.lua**:
   - `boostChipLayout(m: Metrics, count: number): { { frame: Box, icon: Box, name: Box, timer: Box } }`, under the pill stack: `hud = hudLayout(m,0).hud`, `frame_i = box(hud.x, hud.y + hud.h + GAP + (i-1)*(h + gap), hud.w, h)` (compact or regular tokens).
   - Frame-relative: `icon = box(pad, pad, h-2pad, h-2pad)`, `timer = box(w - textRight - timerW, 0, timerW, h)`, `name = box(h + 2, 0, w - h - 2 - textRight - timerW - textGap, h)`.
   - `{}` if a frame is not `UiTheme.inside` or overlaps the toast or `tutorialBarLayout(m).frame`.
   - `boostStripHeight(m, count)`: 0 if count ≤ 0, otherwise `count*h + (count-1)*gap + GAP`.
   - `miniCardBoxes(m, count, chips: number?)`: first card's top + `boostStripHeight(m, chips or 0)`; other callers keep the 3-card reserve, which still holds 1 chip (40 px ≤ 70) + the 2 real cards.
   - Slot (probed): phone 666×374 chip (530,111,128×24), shared with the sign details and the docked tutorial, so it hides while they show (`visible`); PC 1280×720 chip (1100,181,160×32), mini cards move to y 227.
3. **main.server.lua**: require `BoostHud`. After the boosts `every` block, add `local function refreshBoostAttributes(): (boolean, number, number)`. For each player in `Players:GetPlayers()`: `companyId = saveSlots:activeCompanyId(player.UserId)`, `value = BoostHud.serverValue(if companyId then companies:boostSeconds(companyId) else nil)`, and set `CashRushLeft` only if it differs; `return true, 0, 0`.
   - The boosts pass calls `refreshBoostAttributes()` after `tickBoostsAll` and returns its results; add `every(BoostHud.RefreshSeconds, "boost attributes", refreshBoostAttributes)` (grants show within 1 s).
4. **BoostChips.lua** (ModuleScript):
   - `BoostChips.mount(gui: ScreenGui, isVisible: () -> boolean, onCountChanged: () -> ())`, `BoostChips.layout(m: UiTheme.Metrics)`, `refresh()` (apply visibility), `count(): number` (chips shown).
   - Per Timed entry: Frame `"BoostChip_" .. key` under gui, HUD-pill style (`UiKit.Colors.Row`, `UiKit.card`, `Active=false`, `Visible=false`).
   - Icon: `UiKit.iconBadge(frame, entry.icon, icon.w, "Gold")` plus ImageLabel "Art" from `UiSkins.content(entry.art)` (as ShopPanel.client.lua:414-430), repainted on `UiSkins.onReady`.
   - Labels "Name" (`localized(entry.nameKey)`, left) and "Timer" (right, `AutoLocalize=false`): DarkText, TextScaled, UITextSizeConstraint max (compact)maxText, min minText.
   - On attribute change store `left`, `at = os.clock()`; a `task.wait(0.25)` loop sets Timer = `formatLeft(shownSeconds(left, os.clock()-at, ShopConfig.BoostTickSeconds))` when changed. Shown = seconds > 0 and `isVisible()`; a change in the count calls `onCountChanged()`.
5. **UiController.client.lua**:
   - Mount after the mini cards: `isVisible` = `BoostHud.visible({ hudVisible = hud.Visible, detailsOpen = detailsOpen, compact = currentMetrics.compact, heldModal = UiKit.heldModal(), tutorialStep = player:GetAttribute("TutorialStep") })`, `onCountChanged = updateMiniCards`.
   - In `updateMiniCards`, call `BoostChips.refresh()` first, then use `UiTheme.miniCardBoxes(currentMetrics, #wanted, BoostChips.count())`.
   - Call `BoostChips.layout(m)` where `signDetailsLayout(m)` is applied (line ~704).
   - Add `"TutorialStep"` to the attribute loop at line ~565, and add `updateMiniCards()` at the end of `updateChrome`.
6. **Localization.lua**: add `boostChipCashX2` next to `shopBoostActive` in `en` ("x2 Cash") and `de` ("x2 Geld"). The `de` entry is not shown at launch (`LaunchLanguage = "en"`) but is required by the parity test (Localization_Test.lua:76-83).

## Tests (headless)
`BoostHud_Test.lua`:
| Test name | Asserts |
|---|---|
| format: mm:ss, h:mm:ss | 0→"00:00", 59→"00:59", 1800→"30:00", 3599→"59:59", 3600→"1:00:00", 3661→"1:01:01", 57600→"16:00:00", -5→"00:00" |
| countdown | shownSeconds (65,0,5)=65, (65,3.7,5)=62, (65,12,5)=60, (3,5,5)=0, (0,1,5)=0, (nil,0,5)=0, (0/0,0,5)=0 |
| server value | nil→0, -1→0, NaN→0, "9"→0, 12.7→12, 1e9→57600 |
| timed list: no passes | one entry; its product has `grant.boostSeconds`, none is a "Passes" product; art in `UiAssets.Pieces`; nameKey in en and de |
| visibility | shownSeconds(0,…)=0; visible false for detailsOpen, !hudVisible, compact+Stocking+"Stock"; true for compact+Stocking+"Done", desktop+Stocking+"Stock", plain HUD |
| layout: no overlap | 666×374, 667×317, 780×302, 750×332, 780×281, 720×405, 960×542, 1024×710, 1280×720, 1366×768, 1920×1022: one chip, inside; misses hud, toast, rail of hudLayout(m,8), tutorialBarLayout(m) and (m,false,true), getCashBox(m,nil), deliverLine, offer/celebration frames, social toast, storm banner, actionTileLayout(m,5); children inside the frame |
| layout: text fits, cards move | `hudTextWidth("x2 Cash", minText) <= name.w` and `hudTextWidth("16:00:00", minText) <= timer.w`. On desktop sizes with 3 reserved cards, every `miniCardBoxes(m,2,1)` card misses the chip and ends at or above the bottom of `miniCardBoxes(m,3)[3]` |

## Playtest (Studio, via playtester)
Step `114 BOOST_HUD` (113 is FIXTURE_MOVE on wip/CM2-LAYOUTFREE-b), needs `{ "03" }`.
1. `call("shopSetBoost", {userId=R.userId, seconds=65})` → within 3 s `CashRushLeft` is in 60..65.
2. Wait 6 s → the value is ≥5 lower and still > 0. Client (MCP or eye): `PlayerGui.ChristmasMarketUI.BoostChip_CashX2` is Visible, Name "x2 Cash", and the Timer shows "01:0x" and counts down each second.
3. `shopSetBoost` seconds=4 → within 8 s the value is 0 and the chip is not Visible.
4. Cleanup (pcall, also on failure): `shopSetBoost` seconds=0.
- Owner look-check if Studio is hidden: ≥720 px and phone emulator 666×374: sharp icon, no overlap, chip hides on sign tap.

## Acceptance
- `lune run tools/check.luau` CHECK PASS; test count = the post-HOTFIX3 baseline + 7.
- Cash Rush from any source shows the same chip, counting play time only; hidden at 0; passes never shown; text only via Localization.

## Out of scope
The shop's "Active" line, pass chips, Rested (instant), new art, any change to granting or ticking.
