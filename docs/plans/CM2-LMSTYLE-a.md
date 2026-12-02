# CM2-LMSTYLE-a — Pricing tab in the Tree Supplier style

Planner: Opus 5.5. Pipeline: `cm2-task`. All decided; if something is missing, stop and report.

## Goal
Pricing looks like the Tree Supplier (`06_*`): action row (Automatic/Manual), green banner, one full-width card per species (icon row, -5/-1/price/+1/+5 stepper), summary column. Same requests and payloads as today.

## Source of truth
DECISION_LOG 2026-12-02 (CM2-LMSTYLE); backlog entry + "Rules for all LMSTYLE parts"; plan CM2-LMSTYLE-0; CM2-G7/PRICEFIT behaviour.
**Ruling (ticket (b) fake remote):** headless cannot build Instances, so both request calls move into pure `PricingView` helpers taking `request`; the tab passes `context.request`; actions and payloads byte-identical.

## Implementer tier
Tier: M. Reason: client tab rebuild plus layout maths; request path unchanged (fake-remote test).

## Skill checks
- roblox-gui: boxes from the measured page via `UiTheme`; no literal sizes/colours/fonts in the client (`ui_scan` 0).
- roblox-gui: row boxes inside the row, pairwise disjoint; controls >= `UiTheme.MinTouch`.
- roblox-gui: layout hook connects once (`TabLayout.onLayout`). roblox-localization: new text only as keys, `en` + `de`. roblox-luau-patterns: `--!strict`, exported type.
- collaboration-mode: done = checks PASS, Studio readings queued; never claim a Studio run.

## Files
| File | Change |
|---|---|
| `src/shared/UiTheme.lua` | `PricingRowLayout` type, `UiTheme.pricingRowLayout` |
| `src/shared/PricingView.lua` | `requestSetPrice`, `requestAuto` |
| `src/shared/Localization.lua` | 3 keys en + de |
| `src/client/LotManagerTabs/PricingTab.lua` | rebuilt on TabLayout |
| `tests/studio/Cases/{UiTheme,PricingView}_Test.lua`, `tests/headless/run.luau` | tests below |
| `tests/studio/Cases/Localization_Test.lua` | 3 keys into the CM2-G7 key list |

`TabLayout.lua`, `SupplierTab.lua`, `pricingCardLayout` and its tests stay.

## Data and config
| Key | en | de |
|---|---|---|
| `pricingModeAuto` | `Automatic` | `Automatisch` |
| `pricingModeManual` | `Manual` | `Manuell` |
| `pricingSummaryLine` | `%s · $%d` | `%s · %d $` |

## Steps
1. **`UiTheme.pricingRowLayout(RW: number, wide: boolean): PricingRowLayout`** after `tabRowLayout`; type `{minus5, minus1, price, plus1, plus5, well, picture, sentiment, wholesale, margin, sizes: Box, height: number}`. `b, q, h, cy, ps, p2, g` = wide `60, 96, 84, 12, 56, 8, 8`, else `44, 56, 52, 4, 36, 4, 4`. `take(w)` as in `tabRowLayout` from `x = RW - p2`: plus5 `take(b)`, plus1 `take(b)`, price `take(q)`, minus1 `take(b)`, minus5 `take(b)`. `well = box(minus1.x - 2, cy - 2, plus1.x + plus1.w - minus1.x + 4, b + 4)`; `picture = box(p2, floor((h - ps)/2), ps, ps)`; `tx = p2 + ps + g`; `sentiment = box(tx, 4, max(0, x - tx), h - 8)` (row 1). Row 2: `wholesale = box(p2, 4, RW - 2*p2, floor(h/2) - 4)`, `margin = box(p2, floor(h/2), RW - 2*p2, floor(h/2) - 4)`. Row 3: `sizes = box(p2, 4, RW - 2*p2, h - 8)`. `height = h`.
2. **PricingView** (type `Request = (string, {[string]: any}) -> any`):
   - `requestSetPrice(request: Request, speciesId: string, mediumPrice: number): any` → `return request("Pricing.SetMediumPrice", { speciesId = speciesId, mediumPrice = mediumPrice })`.
   - `requestAuto(request: Request, automatic: any): any` → `return request("Pricing.SetAuto", { enabled = not (automatic == true) })`.
3. **PricingTab build.** Keep verbatim: types, debounce, `step`, `send` (its request line becomes `PricingView.requestSetPrice(context.request, speciesId, sent)`), pending/inFlight/autoBusy state, `showPrice`, status texts, `context.refresh()` calls, `render` guards, sentiment icon. Remove `COLUMN_WIDTH`, `CARD_TOP`, step x values, the old labels/autoButton, `pricingCardLayout`. Build order:
   - `page.CanvasSize = UDim2.new()`; `header = TabLayout.header(page, {{name="PricingAuto", text=localized("pricingModeAuto")}, {name="PricingManual", text=localized("pricingModeManual")}}, "PricingPill", "PricingInfo", "PricingStatus", "PricingList")`; `header.pill.Visible = false`.
   - `banner = TabLayout.banner(list, "PricingBanner", "BannerText", "BannerButton", "")`; `banner.button.Visible = false`.
   - Per `SpeciesOrder` id: `TabLayout.card(list, "Price_" .. id, displayName, "")`; row frames `Row1..Row3` (transparent, no border) in the card. Row1: `StepWell` (as `TabLayout.stepperRow`'s well), `Picture` via an `ensurePicture` copy of SupplierTab's (`UiKit.iconBadge(row1, UiTheme.SpeciesIcons[id] or "tree", px, "PineTint", "Pine")`), `Sentiment` (15, wrapped, Y centre), `Price` (`UiKit.label(row1, "Price", "", 17, true)`, X centre), buttons `Minus5, Minus1, Plus1, Plus5` (`UiKit.button(row1, name, fmt("pricingStep", delta), colors.Sand, 17)` → `step`). Row2: `WholesaleTypical`, `Margin` (15). Row3: `Sizes` (15, wrapped, Y centre).
   - `summary = TabLayout.summary(page, {frameName="PricingColumn", titleName="PricingSummaryTitle", titleText=localized("pricing"), titleIcon="pricing", linesName="PricingLines", countName="PricingMode", totalName="PricingTotal", secondaryName="PricingSecondary", secondaryText="", primaryName="PricingPrimary", primaryText="", recentTitleName="PricingRecentTitle", recentTitleText="", recentPrefix="PricingRecent", recentCount=0})`.
   - `infoCard = TabLayout.infoCard(page, "PricingInfoCard", "InfoText")`, text `PricingView.ruleText(fmt) .. "\n\n" .. localized("pricingAutoHint")`; `header.info` toggles it as in SupplierTab.
4. **`renderView()`** (from `TabLayout.onLayout(page, applyLayout)` and end of `render`): width/height as SupplierTab 563-564; `frame = tabFrameLayout(metrics, width, height, true, 2)`; if `frame.summary == nil`, recompute with `false` (narrow: no column, no empty bar). `applyHeader`; info icon as SupplierTab 568-573; `applySummary(summary, frame, metrics, false)`; `listWidth = TabLayout.listWidth(header, frame)`; `l = tabListLayout(metrics, listWidth, true, 3, #shown)` (`shown` = visible cards in order); `applyBanner(banner, l, frame.textSize)`, then if `l.banner`: `TabLayout.place(banner.text, { x = 12, y = 0, w = l.banner.w - 24, h = l.banner.h })`. Per shown card: `applyCard(parts, l, index, listWidth, frame.textSize)`; `rowWidth = listWidth - 2*l.pad`; `rl = pricingRowLayout(rowWidth, l.wide)`; row r at `(l.pad, l.header + (r-1)*l.rowPitch, rowWidth, l.rowHeight)`, children from `rl`. Sizes: labels `frame.textSize`, step buttons `l.stepSize`, Price `l.qtySize`. `UiKit.setCanvasHeight(list, l.contentHeight)`.
5. **`render` texts:** no data → cards hidden, status `localized("loading")`, both actions `Active = false`. Data → `PricingAuto` `colors.Selected` + `setSelected` if `pricing.automatic == true`, else `PricingManual`; banner `PricingView.autoText(pricing.automatic, fmt) .. "\n" .. PricingView.ruleText(fmt)`; `PricingLines` = shown species joined by `"\n"`, each `fmt("pricingSummaryLine", view.name, entry.mediumPrice)`; `PricingMode` = `autoText`; status Visible = `text ~= ""`.
6. **Actions:** `setAuto(target: boolean)` returns if `autoBusy`, no `lastPricing`, or `(lastPricing.automatic == true) == target`; else today's body with `PricingView.requestAuto(context.request, pricing.automatic)`. `PricingAuto` → `setAuto(true)`, `PricingManual` → `setAuto(false)`.

## Tests (headless)
| File | Test name | Asserts |
|---|---|---|
| `UiTheme_Test.lua` | `pricing row layout pins (CM2-LMSTYLE-a)` | pins below |
| `UiTheme_Test.lua` | `pricing tab fits every screen (CM2-LMSTYLE-a)` | every `supplierScreens()` via `supplierPage`: frame as step 4; `LW = list.w - 22`; `tabListLayout(m, LW, true, 3, 4)`; `pricingRowLayout(LW - 2*pad, wide)` boxes inside `RW x rowHeight`, row-1 boxes disjoint, controls >= MinTouch, `sentiment.w >= 56`, `height == rowHeight`; `textSize >= 14`, step/qty/name sizes >= textSize; with a column `summary.x - list.w <= 16` and `summary.x + summary.w == W`; 1565x730: `LW == 821`, summary `(859,0,380,610)`; 844x390: summary present, `LW == 506` |
| `PricingView_Test.lua` | `sends today's pricing requests through a fake remote (CM2-LMSTYLE-a)` | fake records `(action, payload)`, its `{ok = true}` is returned; `requestSetPrice(fake, "DouglasFir", 45)` → `"Pricing.SetMediumPrice"`, payload exactly `{speciesId="DouglasFir", mediumPrice=45}`; `requestAuto(fake, false)`/`nil` → `"Pricing.SetAuto"`, `{enabled=true}`; `(fake, true)` → `{enabled=false}` |
| `run.luau` | `client > PricingTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-a)` | PricingTab source has `WaitForChild("TabLayout")`, `UiTheme.tabListLayout(`, `UiTheme.pricingRowLayout(`, `PricingView.requestSetPrice(context.request, speciesId, sent)`, `PricingView.requestAuto(context.request, pricing.automatic)`; none of `context.request(`, `COLUMN_WIDTH`, `pricingCardLayout` |

Pins `pricingRowLayout` (x,y,w,h):
| RW, wide | minus5 | minus1 | price | plus1 | plus5 | well | picture | sentiment | wholesale / margin / sizes |
|---|---|---|---|---|---|---|---|---|---|
| 797, true | 421,12,60,60 | 489,12,60,60 | 557,12,96,60 | 661,12,60,60 | 729,12,60,60 | 487,10,236,64 | 8,14,56,56 | 72,4,341,76 | 8,4,781,38 / 8,42,781,38 / 8,4,781,76 |
| 494, false | 242,4,44,44 | 290,4,44,44 | 338,4,56,44 | 398,4,44,44 | 446,4,44,44 | 288,2,156,48 | 4,8,36,36 | 44,4,194,44 | 4,4,486,22 / 4,26,486,22 / 4,4,486,44 |

## Playtest (Studio, via playtester)
Not now; queue in "Studio-Test ausstehend" (desktop next batch; phones PC-14):
1. Desktop 1564x730 `openmanager "Pricing"`: screenshot vs `06_*`.
2. Douglas Fir `Plus1` once → status "Douglas Fir now sells for $N as a medium tree."; `PricingLines` shows $N after refresh.
3. `PricingAuto`, then `PricingManual` → banner and `PricingMode` follow ("Automatic pricing is on/off.").
4. Phones 844x390 (column), 667x317 (none): nothing clipped.

## Acceptance
- `lune run tools/check.luau` PASS, `1097/1097` (1093 + 4); `lune run tests/tools/ui_scan.luau` 0.
- Ticket (a): fit test + pins PASS. (b): fake-remote test + source check PASS; no server/Protocol/save file in the diff.

## Out of scope
LMSTYLE-b/-c, LMTABS, server/Protocol/save changes, new pricing features.
