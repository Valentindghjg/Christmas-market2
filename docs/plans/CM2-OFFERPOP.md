# CM2-OFFERPOP — Rotating Robux offer popup

Planner: `planner` (Opus 5.5). Pipeline: `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
Every 5 min after a save loads, one buyable Robux product pops up for 20 s in the festive window style; offers rotate. Kid-safe: no pressure wording, skipped during the tutorial or over any window.

## Source of truth
Backlog CM2-OFFERPOP (PROVISIONAL kid-safe defaults); DECISION_LOG 2026-11-30 "offer popup"; GAME_DESIGN §11 "no dark patterns"; PRODUCT_SPEC products wired by ID.

## Implementer tier
Tier: M. Reason: client timer/gate state machine, pure logic and layout; no server, remote, save, money or receipt change (Buy reuses `Shop.Prompt`, eligibility from `Shop.Catalog`).

## Skill checks
- gui: phone first; popup clear of rail, sign, toast row, mini cards; targets ≥ 44; create once, toggle Visible; boxes from pure `UiTheme`.
- input/localization: `UiKit.onActivated` only; new text = keys en + de.
- monetization (conflict 8): only non-zero, `ready` products with catalog state `Buy`; client never calls MarketplaceService; price = server catalog price.
- collaboration-mode: no purchase logic touched; no purchase confirmed in Studio.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/ShopConfig.lua`, `UiTheme.lua` | Change | `ShopConfig.Offer`; `UiTheme.OfferPopup`, `offerPopupLayout` |
| `src/shared/OfferRotation.lua` | New | pure gate, candidates, rotation, icon |
| `src/client/OfferPopup.client.lua` | New | popup UI, timer, Buy/X |
| `src/shared/Localization.lua` | Change | key `offerFrom` |
| `tests/studio/Cases/OfferRotation_Test.lua` (New), `UiTheme_Test.lua`, `Localization_Test.lua` | | tests below |

## Data and config
- `ShopConfig.Offer = { intervalSeconds = 300, showSeconds = 20 }` (OWNER DECIDED 2026-11-30: "alle 5 min", "20 sekunden").
- `UiTheme.OfferPopup = { width = 340, height = 150, compactWidth = 320, compactHeight = 120, pad = 10, picture = 56, compactPicture = 40, buyWidth = 140 }` (PROVISIONAL; widths ≥ `Festive.garlandMinWidth` 320 so the garland shows).
- Icons (PROVISIONAL; no product art exists): Starter `gift`, Passes `shop`, Cash `cash`, Boosts `clock`, else `shop`.
- No save field, no remote, no new action.

## Steps
1. **`OfferRotation.lua`** (`--!strict`, requires `ShopConfig` for the type only):
   - `export type GateState = { companyReady: boolean, hasPlot: boolean, tutorialStep: unknown, modal: string?, baseLayer: boolean, computerOpen: boolean }`
   - `OfferRotation.gate(s: GateState): string` → first of `"NotReady"`, `"NoLot"`, `"Tutorial"` (step not "Done"/"Skipped", nil included), `"Modal"`, `"BaseLayer"`, `"Computer"`, else `"Show"`.
   - `OfferRotation.candidates(products: { ShopConfig.Product }, catalog: { any }?): { string }` → keys in `products` order with numeric `id > 0`, `ready`, and a `catalog` entry with that key and `state == "Buy"`; catalog not a table → `{}`.
   - `OfferRotation.nextKey(candidates: { string }, lastKey: string?): string?` → nil if empty; if `lastKey` is in the list, the one after it (wraps); else `candidates[1]`.
   - `OfferRotation.icon(category: string): string` per the table above.
2. **`UiTheme.lua`**: `export type OfferPopupLayout = { frame: Box, picture: Box, from: Box, name: Box, description: Box, price: Box, buy: Box, close: Box, showDescription: boolean }` and `UiTheme.offerPopupLayout(m: Metrics): OfferPopupLayout?`. `w, h, pic` = compact or desktop values; `o = festiveOutset(m)`; `toast = hudLayout(m, 0).toast`; `frame = box(floor((m.width - w) / 2), toast.y + toast.h + GAP + o, w, h)`. Children relative to the padded content, `cw = w - 2*pad`, `ch = h - 2*pad`, `tx = pic + 8`, `tw = cw - tx - 44 - 8`: picture `(0, 0, pic, pic)`; close `(cw - 44, 0, 44, 44)`; from `(tx, 0, tw, 18)`; name `(tx, 18, tw, 24)`; description `(tx, 44, cw - tx, ch - 44 - 44 - 6)`, `showDescription = description.h >= 18`; price `(0, ch - 44, cw - buyWidth - 8, 44)`; buy `(cw - buyWidth, ch - 44, buyWidth, 44)`. nil when the frame grown by `o` is not `inside` the screen or overlaps `hudLayout(m, 4).rail`/`.sign`, `toast` or `miniCardBoxes(m, 3)`.
3. **`OfferPopup.client.lua`**: `gui = UiKit.screenGui("OfferUI", 14)`; Frame `OfferPopup` (PANEL colour, Active, Visible false), `UiKit.window(panel)` (garland on), `UiKit.padding(panel, pad)`. Children: badge from `UiKit.iconBadge(panel, icon, pic, "Header", "Cream")` (destroy and rebuild per show); labels `From` (`offerFrom`, Small, Muted), `Name` (18, truncate), `Description` (Small 13, wrapped, truncate), `Price` (15, wrapped); button `Buy` (`shopBuy`, Primary); button `Close` (text `closeGlyph`, `setButtonKind("close")`, `setIcon("close","left")`, then `UiKit.cornerClose`). Place via `UiKit.onLayout(gui, …)`; layout nil → hide, slots report `"NoRoom"`.
   - Gui attributes: `OfferState` (`"Waiting"`, a gate reason, `"Shown"`, `"NoOffers"`, `"Unavailable"`, `"NoRoom"`, `"Prompted"`), `OfferKey` (last shown).
   - Timer: `interval()`/`show()` = `ShopConfig.Offer` values, except in Studio (`RunService:IsStudio()`) when gui attribute `StudioIntervalSeconds`/`StudioShowSeconds` is a number ≥ 1. `nextAt: number?`: `CompanyReady` true → `os.clock() + interval()`, else nil + hide; a Studio attribute change resets a non-nil `nextAt`. One `task.spawn` loop, `task.wait(0.5)`: when `nextAt` and `os.clock() >= nextAt` → `nextAt += interval()` (if still behind, `os.clock() + interval()`), then `runSlot()`.
   - `runSlot()`: skip if visible; `GateState` from attributes `CompanyReady`, `PlotId` (string), `TutorialStep` and `UiKit.heldModal()`, `baseLayerOpen()`, `isComputerOpen()`; reason ≠ `"Show"` → `OfferState = reason`, return (the rotation does not advance). Else `UiKit.request(shopAction, "Shop.Catalog", {})`; not ok → `"Unavailable"`. Re-check the gate after the request. `key = nextKey(candidates(ShopConfig.Products, data.products), lastKey)`; nil → `"NoOffers"`. Show: name via `ShopConfig.textKeys`, description as ShopPanel `describe`, price `localizedFormat("shopPrice", entry.price)`, `UiKit.claimModal("Offer", hide)`, Visible true, `lastKey = key`, `OfferState = "Shown"`, `OfferKey = key`, hide after `show()` s (token-guarded `task.delay`).
   - `hide()`: no-op if hidden; token += 1, Visible false, `UiKit.releaseModal("Offer")`.
   - Close → `hide()`. Buy (guard `buyInFlight`) → `UiKit.request(shopAction, "Shop.Prompt", { productKey = key })`; ok → `OfferState = "Prompted"`, `hide()`; else `Price.Text` = error text via the ShopPanel `ERROR_KEYS` map (copy it), fallback `shopErrorUnavailable`.
   - While shown, hide on `onComputerToggled(true)`, `CompanyReady` ≠ true or an active `TutorialStep`; other claims close it via the coordinator.
4. **`Localization.lua`**: en `offerFrom = "From the shop"`, de `offerFrom = "Aus dem Shop"`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| OfferRotation_Test | "gate order and reasons" | each reason alone; clear → Show; step nil/"Order" → Tutorial, "Done"/"Skipped" pass; NotReady first |
| OfferRotation_Test | "candidates skip zero IDs, not ready and not buyable" | real Products + catalog all `Buy` → the 12 created keys in order; fake id-0 ready product excluded; `Owned`/`ComingSoon` excluded; nil catalog or no products → `{}` |
| OfferRotation_Test | "rotates and wraps" | `{A,B,C}`: nil→A, A→B, C→A, unknown→A; `{}`→nil |
| OfferRotation_Test | "config and icons" | `Offer.intervalSeconds == 300`, `showSeconds == 20`; icons per table |
| UiTheme_Test | "offer popup clears the HUD" | MATRIX + PHONES: non-nil, grown frame inside and clear of rail(4), sign, toast, mini cards(3); w ≥ 320; children inside content, buy/close/price/name disjoint, buy/close h ≥ 44; `showDescription` compact false, desktop true; 400x200 → nil |
| Localization_Test | "offer text has no urgency words" | en + de of `offerFrom`, `shopBuy`, `shopPrice`, `closeGlyph` and every candidate's name/desc keys contain no whole word (any case) of now, hurry, limited, last, chance, only, today, expires, ends, left, quick, fast, miss, jetzt, schnell, nur, heute, letzte, begrenzt, verpasse, endet; `offerFrom` added to the ≤ 3 words list |

## Playtest (Studio, via playtester)
Smoke + O1-O6. Paths under `PlayerGui`, press via `StudioUiHook`; tutorial done/skipped save; client sets `OfferUI` attributes `StudioIntervalSeconds = 8`, `StudioShowSeconds = 5`.
1. O1 Desktop: within 9 s `OfferUI/OfferPopup` Visible, `OfferState` "Shown", `OfferKey` set; children Badge, From, Name, Description, Price, Buy, Close and `Garland`; screenshot. Hidden after 5 s. Two more slots: keys follow the `ShopConfig` order of buyable products; record all three.
2. O2 Close while shown → hidden at once; the next slot shows the following key.
3. O3 Skip: Shop open (`HudRailUI/Rail/ShopButton`) across a slot → `OfferState` "Modal", popup hidden; close Shop → next slot shows the key that was due. Client `LocalPlayer:SetAttribute("TutorialStep", "Order")` → next slot "Tutorial"; restore the old value.
4. O4 Popup shown, press ShopButton → popup hides, Shop opens.
5. O5 Buy once → popup hides, `OfferState` "Prompted", Roblox purchase dialog appears (screenshot); do NOT confirm, cancel it; `RobuxSpent` unchanged.
6. O6 Phone preset "CM2 Phone 666x374": popup shown, `probe "OfferUI"` and `probe ""` 0 problems; Close 44x44 inside the panel; screenshot. Then clear both Studio attributes.

## Acceptance
- `lune run tools/check.luau` PASS; tests 962/962 (956 + 6; if the base differs, base + 6).
- (a) popup with garland, picture, name, price, Buy and X; 20 s, every 5 min; zero-ID/not-ready/not-buyable skipped; no products → no popup; tutorial/window → slot skipped; (b) Buy uses `Shop.Prompt`, X closes, no new remote; (c) strings via keys, word test PASS; (d) O1-O6 PASS, no purchase completed.

## Out of scope
Server changes, new products or IDs, product art, a mute toggle, analytics. Name "Cash Rush" unchanged (not timed pressure). Policy/consumer-law check stays with the release checklist.

## Amendment 1 (2026-12-01, planner)
Cause: at phone 780x281 the compact rail `hudLayout(m, 4).rail` wraps its 4th button into an overflow row (x 8..248, y 8..148); the toast-based frame (grown y 142) overlaps it, so step 2 returned nil and `UiTheme_Test > offer popup clears the HUD` failed. Decision: option 1 (drop below the rail), the test stays unchanged (non-nil for every MATRIX + PHONES size).
- Step 2 delta, after computing `frame` and `grown`, before the `inside` check: `local rail = UiTheme.hudLayout(m, 4).rail`; if `UiTheme.overlaps(grown, rail)` then `frame = box(frame.x, rail.y + rail.h + o, w, h)` and recompute `grown`. Only this one shift, no loop; all existing nil checks (inside, rail, sign, toast, mini cards) then run unchanged on the shifted frame. Reuse the same `hudLayout(m, 4)` result for the later checks.
- Effect: 780x281 → frame.y 152, grown 148..276 (touches the rail edge; `overlaps` is strict, so clear). Every size where the toast-based frame already clears the rail is unchanged.
- Test "offer popup clears the HUD": text unchanged; add one assert that at 780x281 the frame is non-nil and `frame.y >= rail.y + rail.h + festiveOutset(m)`.
- `tests/headless/run.luau`: the added `sourcePaths` line `OfferRotation = "src/shared/OfferRotation.lua"` is APPROVED (needed so the headless runner can load the new shared module); no other change in that file.
- Acceptance unchanged: 962/962 (956 + 6).
