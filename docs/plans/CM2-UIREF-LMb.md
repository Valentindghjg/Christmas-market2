# CM2-UIREF-LMb — Tree Supplier centre in the reference structure

Planner (Opus 5.5), 2026-12-01; builds on CM2-UIREF-LM (0e5765c). Missing detail → stop and report.

**Split (M budget):** this plan = Accept (b), (d), (e) minus the text diet; shortening the other deferred keys and emptying `DEFERRED` = **CM2-UIREF-LMc** (S).

## Goal
A first-time player finds suggested order, species rows and "Your order" at a glance.

## Source of truth
Mockup `docs/ui-mockup/index.html` `#s4`/`#p4`; backlog entry. Where (e) and the mockup differ, (e) wins (demand arrow; details behind "i"). Deviation: no title row (the tile names it).

## Implementer tier
Tier: M. Reason: client layout of one tab plus pure layout functions and tests; no server, request or validation change.

## Skill checks
- gui: phone first (844x390, 780x281, 667x317); shown boxes never overlap; touch ≥ 44x44; create once; cart limits stay `SupplierCart.maxAdd`.
- input: controls keep `UiKit.onActivated`. localization: en + de together, `%` args keep order. luau-types: `--!strict`, narrow optional boxes.
- collaboration-mode: PROGRESS records the deviation, the stacked fallback and the LMc split.

## Files
`src/shared/UiTheme.lua` (replace `supplierPanelLayout`/`supplierRowLayout` and types by 4 typed functions), `src/client/LotManagerTabs/SupplierTab.lua`, `src/shared/Localization.lua`, `tests/studio/Cases/UiTheme_Test.lua`, `Localization_Test.lua`.

## Layout (`UiTheme.lua`; `box(x,y,w,h)`; `a|b` = big|compact; big = `not m.compact`)
**`supplierCentreLayout(m, W, H, sellView)`** (page content size). `stacked = W < 600`. Buy, not stacked: `oW = 380|200`, `order = box(W-oW,0,oW,H)`, `L = W-oW-(16|8)`; else `order = nil`, `L = W`. Stacked buy: `barH = 60|52`, `bar = box(0,H-barH,W,barH)`, `barPlace = box(W-160, bar.y+floor((barH-44)/2), 160, 44)`, `barClear = box(barPlace.x-64, barPlace.y, 56, 44)`, `barTotal = box(0, bar.y, barClear.x-8, barH)`; else all nil. `off = 6|0`, `topH = 56|44`, `rw = 160|84`; `info = box(L-44,off,44,44)`, `refresh = box(L-52-rw,off,rw,44)`, `mw = min(240|160, floor((L-68-rw)/2))`, `modeBuy = box(0,off,mw,44)`, `modeSell = box(mw+8,off,mw,44)`, `status = box(0,topH+4,L,20)`, `list = box(0,topH+28,L,(bar and bar.y-8 or H)-topH-28)`, `infoCard = box(L-iw,topH+4,iw,ih)`, `iw = min(L,520|360)`, `ih = min(H-topH-4,300|200)` (overlay), `textSize = 15|14`.
Pins: 1920x1022 buy (W 1298, H 816): order (918,0,380,816), info (858,6,44,44), refresh (690,6,160,44), list (0,84,902,732). 844x390 buy (736,296): order (536,0,200,296), refresh (392,0,84,44), list (0,72,528,224).

**`supplierListLayout(m, LW, sellView, cards)`**. `wide = big and LW >= 640`; `a‖b` = wide‖not. Buy: `rh = 100‖52`, `recommend = box(0,0,LW,rh)`, `recButton = box(LW-272,14,260,72)‖box(LW-124,4,118,44)`, `recText = box(12,0,recButton.x-20,rh)`, `cardsTop = rh+12`; sell: those nil, `cardsTop = 0`. `pad = 12‖6`, `header = 56‖28`, `rowHeight = 84‖52`, `rowPitch = rowHeight+4`, `cardHeight = header+3*rowPitch+pad`, `cardGap = 12‖8`, `cardPitch = cardHeight+cardGap`, `rarW = 160‖90`, `name = box(pad,0,LW-2*pad-rarW,header)`, `rarity = box(LW-pad-rarW,0,rarW,header)`, `contentHeight = cardsTop+max(0,cards*cardPitch-cardGap)`, `nameSize = 22‖15`, `wide`. Card i: `y = cardsTop+(i-1)*cardPitch`; row r in it: `box(pad, header+(r-1)*rowPitch, LW-2*pad, rowHeight)`.

**`supplierSizeRowLayout(RW, sellView, wide)`**: `b,q,mx,sw,h,cy,ps,aw,p2,g = 60,74,96,120,84,12,56,28,8,8 ‖ 44,44,56,96,52,4,36,20,4,4`. Right to left from `x = RW-p2`, each `box(x-w, cy, w, b)` then `x -= w+g`: `sell` (sell view only, w sw), `max` (mx), `plus` (b), `qty` (q), `minus` (b); buy only `arrow = box(x-aw, floor((h-aw)/2), aw, aw)`, `x -= aw+g`. `picture = box(p2,floor((h-ps)/2),ps,ps)`, `tx = p2+ps+g`, `nameLine = box(tx,4,max(0,x-tx),floor(h/2)-4)`, `infoLine = box(tx,floor(h/2),max(0,x-tx),floor(h/2)-4)`, `height = h`. Pin wide buy RW 856: max (752,12,96,60), minus (534,12,60,60), arrow (498,28,28,28), nameLine (72,4,418,38).

**`supplierOrderLayout(m, OW, OH)`**. Big: `p = 20`, `iw = OW-40`, `recentTitle = box(p,OH-p-114,iw,24)`, recent row i `box(p, recentTitle.y+26+(i-1)*22, iw, 22)`, `placeOrder = box(p,recentTitle.y-84,iw,72)`, `total = box(p,placeOrder.y-60,iw,52)`, `count = box(p,total.y-48,iw-104,44)`, `clear = box(p+iw-96,count.y,96,44)`, `title = box(p,p,iw,44)`, `lines = box(p,p+52,iw,max(0,count.y-p-60))`, sizes title/total/button 22/32/22. Compact: `p = 8`, `iw = OW-16`, `placeOrder = box(p,OH-52,iw,44)`, `total = box(p,placeOrder.y-34,iw,30)`, `count = box(p,total.y-48,iw-60,44)`, `clear = box(p+iw-56,count.y,56,44)`, `title = box(p,p,iw,24)`, `lines = box(p,36,iw,max(0,count.y-40))`, `recentTitle = nil`, sizes 15/20/15. Pins: 380x816 placeOrder (20,598,340,72), lines (20,72,340,410); 200x296 placeOrder (8,244,184,44), count (8,162,124,44).

## Steps (`SupplierTab.lua`)
1. Inputs: `W = UiKit.contentWidth(page)`, `H = page.AbsoluteSize.Y - 2*UiTheme.ClipInset`, `LW = UiKit.contentWidth(list)`, `OW, OH = order.w, order.h` (floored); re-layout on the same signals as today. `page.CanvasSize = UDim2.new()`. Page children: `ModeBuy`, `ModeSell` (as today); `RefreshPill` (label, tint `Pine`, icon `clock`, text `string.format("%d:%02d", min, sec)`, "" without data); `InfoButton` (text "", icon `info`, `IconCenter` true; toggles `InfoCard`, `UiKit.setSelected` while open); `SupplierStatus`; `SupplierList` (ScrollingFrame set up like `Page_*`); `OrderColumn` (Frame, `cardSand`); `CartTotal` (`cartTotal`), `ClearCart`, `OrderTrees` (column boxes `total`/`clear`/`placeOrder` + `order.x`, or `barTotal`/`barClear`/`barPlace`); `InfoCard` (`cardSand`, ZIndex 5, hidden; `InfoText` wrapped, scaled, max `textSize`, min 10). Handle gets `shown`: on false, close the info card.
2. List: `Recommend` (fill Pine) with `RecommendText` (Cream) = `recommendTitle .. "\n" .. recommendSummary(trees, #lines)` and `AddRecommended` (as today). Per `GameConfig.SpeciesOrder` a `Card_<id>` (`setCardKind "card"`) with `Name` (Title font) and `Rarity` (`"rarity" .. tree.rarity`, Muted, right). Rows `Row_<id>_<size>`: `Picture` (`iconBadge(row,"tree",ps,"PineTint","Pine")`), `Name` = `supplierSizeLine(sizeName, floor(min/10), floor(max/10))`, `Info` (buy/sell info key), `Demand` (`iconBadge(row,"chevronleft",aw,fill,"Cream")`; High: `Valid`, `Rotation` 90; Low: `Brick`, -90; else hidden), then the existing well and controls. Sell view: cards with any `sellBound > 0` (zero rows disabled); none → `sellNothing`. Canvas: `UiKit.setCanvasHeight(list, contentHeight)`.
3. Column: `OrderTitle` (`cartTitle`), `CartLines` (≤ 5 `cartLineItem(qty, species, sizeName, qty*wholesale)` lines, then `cartLinesMore(rest)`; empty → `cartEmpty`), `CartCount`, `RecentOrdersTitle`, `RecentOrder1..4` (as today). Stacked: column hidden, `CartTotal` = `cartCount .. " · " .. cartTotal`. Sell view: column and bar hidden.
4. `InfoText` lines: `supplierRefresh`; buy: `cartInfo(baysUsed+needed, bayCount, free, capacity, etaMin, etaSec)`; `supplierStockingHint`; `sellBackHint`; `customerStatus`; compact or stacked: the recent order lines.
5. Remove `CartCard`, `CartInfo`, `SellHint`, `StockingHint`, `CustomerLine`, `RefreshLabel`, `DemandChip`. Keep `OrderTrees`, `AddRecommended` and the `CartCount` attribute (Tutorial).

## Localization (en / de)
| Key | en | de |
|---|---|---|
| cartTitle | Your order | Deine Bestellung |
| cartCount | %d trees | %d Bäume |
| cartTotal | Total $%d | Summe %d $ |
| cartLineItem | %d × %s · %s · $%d | %d × %s · %s · %d $ |
| cartLinesMore | + %d more | + %d weitere |
| cartInfo | Bays %d/%d · Space %d/%d · ETA %d:%02d | Plätze %d/%d · Fläche %d/%d · Ankunft %d:%02d |
| addRecommended | Add · $%d | Dazu · %d $ |
| recommendTitle | Suggested order | Vorschlag |
| recommendSummary | %d trees, %d kinds | %d Bäume, %d Sorten |
| supplierSizeLine | %s · %d–%d ft | %s · %d–%d Fuß |
| supplierBuyRowInfo | $%d each · %d left | %d $ pro Stück · %d übrig |
| rarityCommon, -Uncommon, -Rare | Common, Uncommon, Rare | Gewöhnlich, Ungewöhnlich, Selten |

Delete (en, de): `supplierSpeciesRow`, `supplierRowName`, `supplierBuyRowInfoHigh`, `supplierBuyRowInfoLow`, `cartLines`. Others unchanged (LMc).

## Tests (headless)
- UiTheme_Test: delete the six supplier-only tests (lines 884–1028, 1310); in the three other tests drop only the old supplier calls.
- New "supplier centre follows the mockup (CM2-UIREF-LMb)": every pin above.
- New "supplier centre fits every screen": MATRIX + PHONES, both views, W = body.w-22, H = body.h-16; boxes inside, no overlap (`infoCard` exempt), buttons ≥ 44, list.h > 0; 667x317 buy stacked.
- New "supplier size rows fit both views": same screens, LW = list.w-22, RW = LW-2*pad; inside, no overlap, controls ≥ 44, nameLine.w ≥ 80.
- New "supplier order column": 380x816, 200x296 without overlap.
- Localization_Test kid-simple: LABEL_KEYS + `cartTitle, cartTotal, addRecommended, recommendTitle, rarityCommon, rarityUncommon, rarityRare`; `DEFERRED` unchanged (LMc).
Expected 984/984 (−6 +4).

## Playtest (Studio, via playtester)
Studio now; instance `230fae60-3e4c-464e-9e11-822d761af053`; smoke run first.
0. Stale check: Edit `#Source` vs disk bytes (`wc -c`, LF-only `tr -d '\r' < f | wc -c`) for `Shared.UiTheme`, `Shared.Localization`, `Client.LotManagerTabs.SupplierTab`, `UnitTest.Cases.UiTheme_Test`, `…Localization_Test`. Mismatch: set the Edit `Source` to the disk content, re-check; still unequal → BLOCKED.
1. Supplier tile: `Recommend`, 4 `Card_*` × 3 `Row_*`, `OrderColumn`; no `DemandChip`. Screenshot.
2. `AddRecommended` → `CartLines` filled; `OrderTrees` → `RecentOrder1` shows, cash drops by the total.
3. `InfoButton` toggles `InfoCard`; `ModeSell` hides the column.
4. `probe ""` → 0. Phone 844x390 (else queue "Studio-Test ausstehend"): probe 0, screenshot.

## Acceptance
`lune run tools/check.luau` PASS 984/984; ticket (b), (d), (e) minus the text diet; requests unchanged.

## Out of scope
Text diet (LMc), LMTABS, HUD, ICONS; any server, cart-limit or validation change.
