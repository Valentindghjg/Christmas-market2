# CM2-LMSTYLE-c — Land tab in the Tree Supplier style

Planner: Opus 5.5. All decided; if anything is missing, stop and report.

## Goal
Land in the Tree Supplier style (`06_*`): pill, one card per ladder (icon row: picture, state, next step with price, Buy; details: "You need", "You get"), workshop card, summary column. Same requests.

## Source of truth
DECISION_LOG 2026-12-02 (CM2-LMSTYLE); plans LMSTYLE-0/-a/-b; CM2-G9b (`LandView`).
**Requests (byte-identical):** `Progression.BuyLotExpansion {level = target}`, `Progression.BuyParking {tier = target}`, `Progression.BuyHQ {level = target}`; workshop has no request. Two-tap confirm unchanged.
**Ruling:** request and button states move into `LandView` (fake-remote test). No banner. Rows and unlocks stay complete; row colour gives way to "· Done"/"· Missing".

## Implementer tier
Tier: M. Reason: client tab rebuild with layout maths; request path unchanged.

## Skill checks
- roblox-gui: boxes from `UiTheme`; no literal colours/fonts, no `TextSize = <digit>` (`ui_scan` 0, so `MinTextSize` via a named constant); boxes inside rows, disjoint; Buy >= `MinTouch`; narrow pages reflow (stacked details); server decides purchases; `TabLayout.onLayout` once.
- roblox-localization: keys only, en + de, KID3 limit. luau-patterns: `--!strict`, exported types. collaboration-mode: never claim a Studio run.

## Files
| File | Change |
|---|---|
| `src/shared/LandView.lua` | `Request` type, `BUY_ACTIONS`, `requestBuy`, `buttonState` |
| `src/shared/UiTheme.lua` | `LandIcons` after `StaffIcons`; types + `landListLayout`, `landRowLayout` after `staffRowLayout` |
| `src/shared/Localization.lua` | 4 keys en + de (after `landBuyConfirm`) |
| `src/client/LotManagerTabs/LandTab.lua` | rebuilt on TabLayout |
| `tests/studio/Cases/LandView_Test.lua`, `UiTheme_Test.lua`, `Localization_Test.lua`, `tests/headless/run.luau` | tests; 4 keys appended after `"staffSummaryCost"` |

## Data and config
| Key | en | de |
|---|---|---|
| `landNeedsTitle` | `You need` | `Du brauchst` |
| `landGetsTitle` | `You get` | `Du bekommst` |
| `landLine` | `%s · %s` | `%s · %s` |
| `landCostLine` | `%s · $%s` | `%s · $%s` |

KID3 words 2/2/0/0 (limit 8); no allow-list change.
`UiTheme.LandIcons = { LotExpansion = "land", Parking = "land", HQ = "barn", Workshop = "decorate" } :: { [string]: string }`.

## Steps
1. **`LandView`**: `export type Request = (string, { [string]: any }) -> any`;
   - `LandView.BUY_ACTIONS: { [string]: { action: string, field: string } }`: LotExpansion → `Progression.BuyLotExpansion`, `level`; Parking → `Progression.BuyParking`, `tier`; HQ → `Progression.BuyHQ`, `level`.
   - `requestBuy(request: Request, kind: string, target: number): any`: spec nil → `return nil` (no call); else `payload = {}`, `payload[spec.field] = target`, `return request(spec.action, payload)`.
   - `buttonState(offer: any?, confirming: boolean, busy: boolean): (string, boolean)`, today's order: offer nil → `"Hidden", false`; busy → `"Loading", false`; `offer.ready ~= true` → `"NotReady", false`; confirming → `"Confirm", true`; else `"Buy", true`.
2. **`UiTheme.landListLayout(m: Metrics, LW: number, cards: number): LandListLayout`**; type `{ list: TabListLayout, rowsPerCard: number, detailsY: number, detailsHeight: number }`. `rows = 2`, `l = tabListLayout(m, LW, false, rows, cards)`; if `not l.wide`, again with `rows = 4`. Return `detailsY = l.header + l.rowPitch`, `detailsHeight = (rows - 1) * l.rowPitch - 4`.
3. **`UiTheme.landRowLayout(RW: number, wide: boolean, detailsHeight: number): LandRowLayout`**; type `{ buy, picture, statusLine, nextLine, needs, gets: Box, height: number }`. Row 1 = `staffRowLayout(RW, wide)` (buy = hire, statusLine = roleLine, nextLine = infoLine). Details (Row2 coordinates), `p2, g` = wide `8, 12` else `4, 6`: wide side by side, `w = floor((RW - 2*p2 - g) / 2)`, `needs = (p2, 0, w, dH)`, `gets` from `p2 + w + g` to `RW - p2`; narrow stacked, `h = floor((dH - g) / 2)`, `needs = (p2, 0, RW - 2*p2, h)`, `gets = (p2, h + g, RW - 2*p2, dH - h - g)`.
4. **LandTab build.** Keep verbatim: types, `CONFIRM_SECONDS`, `text()`, state vars, `buy()` (its `payload`/`context.request` lines become `local response = LandView.requestBuy(context.request, spec.kind, offer.target)`; `renderButton(kind, offer)` call stays), `showError` (via `showStatus`). SPECS drop `action, field`. Remove the size constants, old helpers (`placeWide` … `clearDynamic`) and page title/status labels. Copy `transparentRow` and `ensurePicture` from EmployeesTab. Build:
   - `page.CanvasSize = UDim2.new()`; `TabLayout.header(page, {}, "LandPill", "LandInfo", "LandStatus", "LandList")`; info button and `TabLayout.infoCard(page, "LandInfoCard", "InfoText")` hidden.
   - Per SPEC and the workshop: `TabLayout.card(list, name, localized(titleKey), "")`, tag and frame hidden. `Row1` (transparentRow): `StatusLine`, `NextLine` (labels, 15, Y centre, truncate AtEnd), `Buy` (`UiKit.button(row1, "Buy", localized("landBuy"), colors.Primary, 15)`; not on the workshop), `Picture` (`UiTheme.LandIcons[kind]`). `Row2`: `Needs`, `Gets` (labels 15, wrapped, `TextScaled`, Y top, `UITextSizeConstraint` with `MinTextSize = DETAILS_MIN_TEXT` (local 11)).
   - `summary`: EmployeesTab's spec, `Staff` → `Land` in names, `titleText = localized("land")`, `titleIcon = "land"`.
5. **`renderView()`**: as EmployeesTab's, without banner; `shown` = visible cards in SPEC order, then workshop; `ll = landListLayout(metrics, listWidth, #shown)`, `l = ll.list`, `rowWidth = listWidth - 2*l.pad`, `rl = landRowLayout(rowWidth, l.wide, ll.detailsHeight)`. Per card: `applyCard`; Row1 `(l.pad, l.header, rowWidth, l.rowHeight)`, Row2 `(l.pad, ll.detailsY, rowWidth, ll.detailsHeight)`; place boxes; labels and Buy `TextSize = frame.textSize`; constraints `MaxTextSize` too. `UiKit.setCanvasHeight(list, l.contentHeight)`.
6. **`renderButton(kind, offer)`**: `LandView.buttonState(offer, <today's window check>, busy)`: `Hidden` → hidden; else visible, `setButton`: `Loading` → `loading`, `NotReady` → `landNotReady`, `Confirm` → today's `landBuyConfirm` text, `Buy` → `landBuy`.
7. **`renderAll()`**: no data → cards hidden, pill `loading`, lines `""`, `renderView()`, return. Pill = `localized(LandView.hqNameKey(data.hq.id))` if `data.hq.id` is a string, else `land`. Per SPEC (section not a table → hidden): StatusLine/NextLine = `text(statusLine/nextLine)` (DarkText); offer nil → Row2 hidden; else Needs = `localized("landNeedsTitle")` then per row (`line = LandView.rowLine(row)`) `"\n" .. fmt("landLine", text(line), localized(if line.met then "landRowDone" else "landRowMissing"))`, Gets = `localized("landGetsTitle")` then per unlock `"\n" .. text(unlockLine(u))`; `renderButton`. Workshop: StatusLine today's unlocked/locked key, NextLine `landComingSoon` (Muted), Needs from `shop.rows`, Gets hidden. `LandLines` (per visible card, newline-joined): no offer → `landLine(title, landMaxed)`; ready → `landCostLine(title, formatMoney(cashCost))`; else `landLine(title, landNotReady)`; workshop `landLine(title, landComingSoon)`; `LandCount = ""`. Then `renderView()`.
8. **`render`, `shown`**: today's, minus the loading-status line; status only via `showStatus` (Text, `Visible = text ~= ""`).

## Tests (headless)
| File | Test name | Asserts |
|---|---|---|
| `LandView_Test.lua` | `sends today's buy requests through a fake remote (CM2-LMSTYLE-c)` | fake returns `{ok=true}`: `("LotExpansion", 2)` → `Progression.BuyLotExpansion` exactly `{level=2}`; `("Parking", 3)` → `Progression.BuyParking {tier=3}`; `("HQ", 2)` → `Progression.BuyHQ {level=2}`; `("Workshop", 1)` → nil; 3 calls |
| `LandView_Test.lua` | `keeps today's buy button states (CM2-LMSTYLE-c)` | nil offer: Hidden,false; busy (even ready+confirming): Loading,false; not ready (even confirming): NotReady,false; ready+confirming: Confirm,true; ready: Buy,true |
| `UiTheme_Test.lua` | `land row layout pins (CM2-LMSTYLE-c)` | pins below |
| `UiTheme_Test.lua` | `land tab fits every screen (CM2-LMSTYLE-c)` | employees fit loop with `ll = landListLayout(m, LW, 4)`, `rl = landRowLayout(RW, l.wide, ll.detailsHeight)`: `height == rowHeight`; boxes inside their row; Row1 disjoint as the staff test; needs/gets disjoint; `rowsPerCard == (l.wide and 2 or 4)`; `detailsY + detailsHeight + 4 + pad == cardHeight`; buy >= MinTouch; `statusLine.w >= 160`; `needs.h >= 3 * textSize`. Pins: 1565x730, LW 821: wide, rows 2, detailsY 144, dH 84, cardHeight 244, content 1012; `(metrics(667, 317), 506, 4)`: rows 4, detailsY 84, dH 164, cardHeight 258, content 1056 |
| `run.luau` | `client > LandTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-c)` | LandTab source has `WaitForChild("TabLayout")`, `UiTheme.landListLayout(`, `UiTheme.landRowLayout(`, `LandView.requestBuy(context.request, spec.kind, offer.target)`, `LandView.buttonState(`; none of `context.request(`, `CARD_TOP`, `ROW_INSET`, `placeWide` |

Pins `landRowLayout` (x,y,w,h):
| RW, wide, dH | buy | picture | statusLine | nextLine | needs | gets |
|---|---|---|---|---|---|---|
| 797, true, 84 | 569,12,220,60 | 8,14,56,56 | 72,4,489,26 | 72,32,489,26 | 8,0,384,84 | 404,0,385,84 |
| 494, false, 164 | 350,4,140,44 | 4,8,36,36 | 44,4,302,22 | 44,26,302,22 | 4,0,486,79 | 4,85,486,79 |

## Playtest (Studio, via playtester)
Not now; queue (desktop batch; phones PC-14):
1. Desktop 1564x730 `openmanager "Land"`: screenshot vs `06_*`; pill = HQ name; four cards; summary lines.
2. Parking, cash >= cost: `Buy` → "Confirm $X"; again → cash drops once, next tier shown.
3. Missing requirement: "Requirements missing" (disabled), line ends "· Missing"; HQ "You get" shows "(coming soon)" unlocks; workshop "Coming soon".
4. Phones 844x390, 667x317: nothing clipped, details stacked (PC-14).

## Acceptance
- `lune run tools/check.luau` PASS, `1107/1107` (1102 + 5); `lune run tests/tools/ui_scan.luau` 0.
- (a) fit test + pins PASS; (b) fake-remote, state, source tests PASS; no server/Protocol/save/`Progression.lua` change.

## Out of scope
LMTABS, server/Protocol/save, banner, "i" card, land art, workshop content.
