# CM2-LMSTYLE-b — Employees tab in the Tree Supplier style

Planner: Opus 5.5. Pipeline: `cm2-task`. All decided; if anything is missing, stop and report.

## Goal
Employees in the Tree Supplier style (`06_*`): pill, banner, one card per role (picture, role and cost/state lines, Hire), break-area card, summary column. Same requests.

## Source of truth
DECISION_LOG 2026-12-02 (CM2-LMSTYLE); backlog entry; plans LMSTYLE-0/-a; CM2-25/26b behaviour.
**Requests (byte-identical):** `Employee.Hire` `{ employeeId = role }`; `BreakAreaMode.start(plotId, context.request, context.refresh)` (sends `Staff.MoveBreakArea` itself; unchanged). No fire/upgrade request exists.
**Ruling:** hire request, button states, error keys move into a new pure `StaffView` (fake-remote test).

## Implementer tier
Tier: M. Reason: client tab rebuild, layout maths, pure view module; request path unchanged.

## Skill checks
- roblox-gui: boxes from `UiTheme`, no literal sizes/colours/fonts (`ui_scan` 0); boxes inside the row, disjoint; buttons >= `MinTouch`; server decides hire; `TabLayout.onLayout` once.
- roblox-localization: new text only as keys, en + de. roblox-luau-patterns: `--!strict`, exported types, pure module.
- collaboration-mode: done = checks PASS, Studio readings queued; never claim a Studio run.

## Files
| File | Change |
|---|---|
| `src/shared/StaffView.lua` | New: `requestHire`, `hireable`, `buttonState`, `errorKey` |
| `src/shared/UiTheme.lua` | type + `staffRowLayout` after `pricingRowLayout` |
| `src/shared/Localization.lua` | 3 keys en + de |
| `src/client/LotManagerTabs/EmployeesTab.lua` | rebuilt on TabLayout |
| `tests/studio/Cases/StaffView_Test.lua` (new), `UiTheme_Test.lua`, `tests/headless/run.luau` | tests below |
| `Localization_Test.lua` | 3 keys into the staff/break-area key list |

## Data and config
| Key | en | de |
|---|---|---|
| `staffSummaryLine` | `%s · %s` | `%s · %s` |
| `staffSummaryCost` | `%s · $%s` | `%s · $%s` |
| `breakAreaCardHint` | `Your staff rest here. Move it anytime.` | `Hier ruht dein Personal. Jederzeit verschiebbar.` |

Amendment (CM2-KID3, default class <= 8 words): hint 7 en / 6 de words; the two summary keys have 0 words (format codes and symbols only). No allow-list change.

## Steps
1. **`StaffView`** (`--!strict`, no requires; `export type Request = (string, { [string]: any }) -> any`):
   - `requestHire(request: Request, role: string): any` → `return request("Employee.Hire", { employeeId = role })`.
   - `hireable(entry: any, cash: number?): boolean`: today's `hireable` body.
   - `buttonState(entry: any, cash: number?, confirming: boolean, busy: boolean): (string, boolean)`, today's order: locked → `"Locked", false`; hired → `"Hired", false`; not hireable → `"NoFunds", false`; confirming → `"Confirm", not busy`; else `"Hire", not busy`.
   - `errorKey(code: unknown): string?`: today's `ERROR_KEYS` moved verbatim; else nil.
2. **`UiTheme.staffRowLayout(RW: number, wide: boolean): StaffRowLayout`**; type `{hire, picture, roleLine, infoLine, text: Box, bar: Box?, height: number}`. `h, bh, hw, ps, p2, g` = wide `84, 60, 220, 56, 8, 8`, else `52, 44, 140, 36, 4, 4`. `hire = box(RW - p2 - hw, floor((h - bh)/2), hw, bh)`; `picture = box(p2, floor((h - ps)/2), ps, ps)`; `tx = p2 + ps + g`; `tw = max(0, hire.x - g - tx)`. Wide: `roleLine = box(tx, 4, tw, 26)`, `infoLine = box(tx, 32, tw, 26)`, `bar = box(tx, 64, min(200, tw), 10)`. Narrow: `roleLine = box(tx, 4, tw, 22)`, `infoLine = box(tx, 26, tw, 22)`, `bar = nil`. Both: `text = box(tx, 4, tw, h - 8)`, `height = h`.
3. **EmployeesTab build.** Keep verbatim: types, `ROLES`, `CONFIRM_SECONDS`, `STATUS_KEYS`, state vars, two-tap `hire` (request line → `local response = StaffView.requestHire(context.request, role)`; `hireable` → `StaffView.hireable(entry, cash)`), `showError` (via `StaffView.errorKey`), MoveBreakArea handler, `render` parsing, `shown`. Remove the size constants, `ERROR_KEYS`, local `hireable`, `place/placeWide`, `layout` and the old page labels. Build:
   - `page.CanvasSize = UDim2.new()`; `header = TabLayout.header(page, {}, "HiredCount", "StaffInfo", "StaffStatus", "StaffList")`; `header.info` hidden; `infoCard = TabLayout.infoCard(page, "StaffInfoCard", "InfoText")` hidden, never opened.
   - `banner = TabLayout.banner(list, "StaffBanner", "BannerText", "BannerButton", "")`; `banner.button.Visible = false`.
   - Per role: `parts = TabLayout.card(list, "Staff_" .. role, localized("staff" .. role), "")`, `parts.tag.Visible = false`, `parts.frame.Visible = false`; `Row1` as PricingTab `transparentRow`: `RoleLine` (label `staff<role>Role`, 15, Y centre), `Info` (label, 15, Y centre), `EnergyBar` (Frame `colors.ListWell`, no border) with `Fill` (`colors.Gold`), `Hire` (`UiKit.button(row1, "Hire", localized("staffHire"), colors.Primary, 15)` → `hire(role)`), `Picture` via `ensurePicture` (PricingTab's, icon `UiTheme.StaffIcons[role]`, `"PineTint", "Pine"`).
   - Break card: `TabLayout.card(list, "BreakArea", localized("breakAreaTitle"), "")`, tag hidden, Visible false; `Row1`: `Hint` (label `breakAreaCardHint`, 15, wrapped, Y centre), `MoveBreakArea` (`UiKit.button`, `breakAreaMove`, `colors.Sand`, 15; today's handler), `Picture` icon `"employees"`.
   - `summary`: PricingTab's `TabLayout.summary` spec with `Pricing` → `Staff` in every name (`StaffColumn`, `StaffLines`, `StaffCount`, ...), `titleText = localized("employees")`, `titleIcon = "employees"`.
4. **`renderView()`** (from `TabLayout.onLayout` and end of `renderAll`): as PricingTab's with `actionCount = 1` in both `tabFrameLayout` calls (no actions; avoids /0); `shown` = visible role cards in `ROLES` order, then the break card if visible; `l = tabListLayout(metrics, listWidth, true, 1, #shown)`; banner, cards and Row1 placed as PricingTab (row 1 only); `rl = staffRowLayout(rowWidth, l.wide)`: Picture, RoleLine, Info (`infoLine`), Hire, EnergyBar (`bar`; `Visible = card.hired and rl.bar ~= nil`); break card Picture, Hint (`text`), MoveBreakArea (`hire`). Labels and buttons `TextSize = frame.textSize`. `UiKit.setCanvasHeight(list, l.contentHeight)`.
5. **`renderCard(role)`** (texts only): no entry → card hidden. Else visible; `card.hired = entry.hired == true`; Info: locked → `staffLocked` in `colors.Muted`; hired → today's `staffStatus` text, `Fill.Size = UDim2.fromScale(energy / 100, 1)`; else today's `staffCost` text (both `colors.DarkText`). Button: `StaffView.buttonState(entry, cash, <today's confirm check>, busy)`; `Locked` → `staffLockedShort`, `Hired` → `staffHired`, `NoFunds` → `insufficientFunds`, `Confirm` → today's `staffHireConfirm`, `Hire` → `staffHire`; today's `setButton`.
6. **`renderAll()`**: `renderCard` each role; break card `Visible = next(entries) ~= nil`; banner text `staffNoWages`, plus `"\n" .. staffNoCashier` when today's no-cashier condition holds. `StaffLines`: per shown role (name = `staff<role>`) hired → `fmt("staffSummaryLine", name, staffHired)`, locked → same with `staffLockedShort`, else `fmt("staffSummaryCost", name, formatMoney(hireCost))`, joined by `"\n"`; `StaffCount.Text = ""`. Then `renderView()`.
7. **`render`**: today's parsing; `header.pill` replaces `hiredCount` (same texts). After every `status.Text` change: `status.Visible = status.Text ~= ""`.

## Tests (headless)
| File | Test name | Asserts |
|---|---|---|
| `StaffView_Test.lua` | `sends today's hire request through a fake remote (CM2-LMSTYLE-b)` | as PricingView's fake: `requestHire(fake, "Cashier")` returns `{ok=true}`, sends `"Employee.Hire"`, payload exactly `{employeeId="Cashier"}` (1 field); same for `"LotWorker"`; 2 calls |
| `StaffView_Test.lua` | `keeps today's hire button states and errors (CM2-LMSTYLE-b)` | cost 100: locked (cash 500) → Locked,false; hired → Hired,false; cash 50 → NoFunds,false; cash nil or 100 → Hire,true; confirming → Confirm,true; +busy → Confirm,false; busy → Hire,false; `hireable` false for locked/hired/cash 50. `errorKey` maps all 5 codes as today; `"Other"`, nil, 5 → nil |
| `UiTheme_Test.lua` | `staff row layout pins (CM2-LMSTYLE-b)` | pins below |
| `UiTheme_Test.lua` | `employees tab fits every screen (CM2-LMSTYLE-b)` | as the pricing fit test, with `actionCount` 1, `tabListLayout(m, LW, true, 1, 4)`, `staffRowLayout(RW, l.wide)`: height == rowHeight; boxes inside; picture/roleLine/hire disjoint; infoLine, text, bar disjoint from picture and hire; `(rl.bar ~= nil) == l.wide`; hire >= MinTouch; `roleLine.w >= 160`; size/column checks as there; 1565x730: `LW == 821`, `l.wide`, summary `(859,0,380,610)` |
| `run.luau` | `client > EmployeesTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-b)` | EmployeesTab source has `WaitForChild("TabLayout")`, `UiTheme.tabListLayout(`, `UiTheme.staffRowLayout(`, `StaffView.requestHire(context.request, role)`, `StaffView.buttonState(`, `BreakAreaMode.start(plotId, context.request, context.refresh)`; none of `context.request(`, `CARD_TOP`, `BAR_WIDTH`, `ERROR_KEYS` |

Pins `staffRowLayout` (x,y,w,h):
| RW, wide | hire | picture | roleLine | infoLine | bar | text |
|---|---|---|---|---|---|---|
| 797, true | 569,12,220,60 | 8,14,56,56 | 72,4,489,26 | 72,32,489,26 | 72,64,200,10 | 72,4,489,76 |
| 494, false | 350,4,140,44 | 4,8,36,36 | 44,4,302,22 | 44,26,302,22 | nil | 44,4,302,44 |

## Playtest (Studio, via playtester)
Not now; queue in "Studio-Test ausstehend" (desktop batch; phones PC-14):
1. Desktop 1564x730 `openmanager "Employees"`: screenshot vs `06_*`; pill "N / M hired"; banner no-wages (+ no-cashier) line.
2. Cashier, cash >= cost: `Hire` → "Confirm $X"; again → "Hired" + energy line; cash drops once.
3. Locked Lot Manager: "Locked" (disabled) and "Requires the Mountain Chalet (HQ 4)."; cash < cost → "Insufficient funds" (disabled).
4. `MoveBreakArea` opens the break-area mode. 5. Phones 844x390, 667x317: nothing clipped (PC-14).

## Acceptance
- `lune run tools/check.luau` PASS, `1102/1102` (1097 + 5); `lune run tests/tools/ui_scan.luau` 0.
- (a) fit test + pins PASS; (b) fake-remote, state and source tests PASS; no server/Protocol/save/`BreakAreaMode.lua` in the diff.

## Out of scope
LMSTYLE-c, LMTABS, server/Protocol/save, new staff features, an "i" card, break-area art.
