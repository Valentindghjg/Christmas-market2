# CM2-LAYOUTFREE-b2 — Layout mode selects and moves each fixture alone (part b2)

Written by `planner-high`; implemented by `implementer-high`; playtested by `playtester`; reviewed by `reviewer` (skill `cm2-task`). Everything below is decided; if something is missing, the implementer stops and reports.

## Goal
In layout mode the player taps or clicks the HQ, any built checkout counter, the netting machine or the break area and moves or turns just that one; decorations work as before; the Loading Bay and the other lot structure stay fixed.

## Source of truth
Owner request 2026-12-06 and base-chat ruling (see `docs/plans/CM2-LAYOUTFREE-b.md`, "Decisions"). Depends on CM2-LAYOUTFREE-a (`LayoutView.fixtureId`, break area in layout mode) and part b1 (`Fixture.Move`, `HqFrame.Layout`, `Fixture<Id>X/Z/Yaw`). Branch `wip/CM2-LAYOUTFREE-b` on top of b1; merge only with b1 after Thu 2026-12-10 09:00. If -a is not merged yet, rebase `wip/CM2-LAYOUTFREE-b` on `wip/CM2-LAYOUTFREE-a` first.

## Implementer tier
Tier: M. Reason: client-only state changes across LayoutMode, DecorPlaceMode and LayoutView; the server action and its validation come from b1.

## Skill checks
- input: tap vs drag via `PlacePointer.isTap`; `gameProcessed` ignored; `PreferredInput` read at render.
- input/gui: gamepad keeps the layout tile hidden (CM2-GAMEPAD R6); no new gamepad bindings.
- gui: phone 666x374 bar unchanged in size (four buttons); header text truncates, no reflow of other elements; one modal owner.
- networking: the client sends only `Fixture.Move {fixtureId, x, z, yaw}`; its preview (`HqMove.checkInput`) never decides.
- localization: new and changed keys in en and de; within CM2-KID3 limits (ERROR class <= 8 words; these keys are not TOAST/HINT class).
- luau: `--!strict`; mapping logic in `LayoutView` (pure, headless-tested).

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/LayoutView.lua | Change | fixture mapping, titles |
| src/shared/Localization.lua | Change | 3 new keys, 3 changed (en, de) |
| src/client/LayoutMode.lua | Change | per-fixture select, glow, Turn, Move |
| src/client/DecorPlaceMode.lua | Change | `startFixtureMove` replaces `startHqMove` |
| tests/studio/Cases/LayoutView_Test.lua, Localization_Test.lua (if it lists keys) | Change | tests |

## Data and config
- Fixture selection ids = `GameConfig.HqMove.FixtureIds` plus `"breakArea"` (-a). Model names: `Stand` = `StarterSalesTent`, `Checkout` = `CheckoutCounter`, `Checkout2` = `CheckoutCounter_2`, `Checkout3` = `CheckoutCounter_3`, `Netting` = `NettingMachine`, `breakArea` = `BreakArea`.
- Localization (en / de):
  - new `layoutCheckoutTitle` = "Checkout %d" / "Kasse %d"
  - new `netBusy` = "Wait until the machine is free" / "Warte, bis die Maschine frei ist"
  - new `netUnreachable` = "Staff could not reach the machine" / "Personal käme nicht zur Maschine"
  - changed `layoutPick` = "Tap something to move it" / "Tippe auf etwas zum Verschieben"
  - changed `layoutHintClick` = "Click anything to move it, then Done." / "Klicke auf etwas zum Verschieben, dann Fertig."
  - changed `layoutHintTap` = "Tap anything to move it, then Done." / "Tippe auf etwas zum Verschieben, dann Fertig."
  - Existing reused: `layoutHqTitle`, `landNetTitle`, `breakAreaTitle`, `layoutHintHq`, `hqBusy`, `hqUnreachable`, `layoutGone`.

## Steps
1. **LayoutView.lua** (replaces the -a mapping):
   - `LayoutView.FIXTURE_ORDER = { "Stand", "Checkout", "Checkout2", "Checkout3", "Netting", "breakArea" }`.
   - `fixtureId(childName: string): string?` per the model-name table; `fixtureModelName(id: string): string?` its inverse.
   - `isFixture(id: unknown): boolean` (id in FIXTURE_ORDER); `canPutAway(id)` = string and not a fixture.
   - `titleKey(id: string): (string, number?)`: Stand -> `layoutHqTitle`; Checkout / Checkout2 / Checkout3 -> `layoutCheckoutTitle`, 1 / 2 / 3; Netting -> `landNetTitle`; breakArea -> `breakAreaTitle`.
2. **DecorPlaceMode.lua**:
   - `DecorPlaceMode.startFixtureMove(fixtureId: string, spot: HqFrame.Placement, request, refresh, onExit, pointer: boolean?): boolean` replaces `startHqMove`; false when `not HqFrame.isFixtureId(fixtureId)` or not `isPlacement(spot)`.
   - The session stores `fixtureId: string?` (replaces the `hq` boolean; `gridOf` and `turn` test `current.fixtureId ~= nil`).
   - Ghost: one plate per `HqFrame.memberBoxes({ [fixtureId] = spot-at-ghost }, fixtureId)` box, named `FixtureGhost_<box.id>` (replaces `HqGhost_*`; Netting gets two plates).
   - `checkSpot`: `HqMove.checkInput(current.input, current.fixtureId, { x, z, yaw })`.
   - `place`: `request("Fixture.Move", { fixtureId = current.fixtureId, x, z, yaw })`.
   - `fadeHq` -> `fadeFixture(plot, fixtureId)`: fades only the model `LayoutView.fixtureModelName(fixtureId)`.
   - Header: `UiKit.localizedFormat`/`localized` of `LayoutView.titleKey(fixtureId)` (number argument only for checkouts).
   - Error keys map (replaces `HQ_ERROR_KEYS` here and in LayoutMode): `OutsideLot` stockOutsideLot, `KeepClear` stockKeepClear, `TooClose` stockTooClose, `HqUnreachable` hqUnreachable, `NetUnreachable` netUnreachable, `HqBusy` hqBusy, `NetBusy` netBusy, `UnknownFixture` layoutGone, `RateLimited`/`DuplicateRequest` shopErrorBusy.
3. **LayoutMode.lua**:
   - Remove `HQ_ID`, `isHqGroupModel`, `hqSpot`, `turnHq`, `moveHq`. New `fixtureSpot(plot, id): HqFrame.Placement` = `HqFrame.placementOf(HqFrame.layoutFrom(attr getter), id)`.
   - `findModel(plot, id)`: if `LayoutView.isFixture(id)`: `plot:FindFirstChild(LayoutView.fixtureModelName(id))` as Model, else nil; else today's Decor lookup.
   - `classify`: own-plot branch uses `LayoutView.fixtureId(node.Name)` (all six); everything else unchanged (bays, fence, parking, sign -> Fixed).
   - `render`: header from `titleKey` for a fixture, decor name otherwise; hint `hintKey(model ~= nil, false, touch, LayoutView.isFixture(current.selected))`; Put away via `canPutAway`.
   - `refreshGlow`: fixture models in `FIXTURE_ORDER` that exist and are not selected, then decor (GlowMax unchanged).
   - `turn`: breakArea -> `turnBreak` (-a); other fixture -> spot = `fixtureSpot`, `turned = {x, z, yaw = (yaw + GameConfig.HqMove.YawStep) % 360}`, precheck `HqMove.checkInput(DecorPlaceMode.plotInput(plot), id, turned)` (fail: reason text, no request), then `request("Fixture.Move", { fixtureId = id, x = turned.x, z = turned.z, yaw = turned.yaw })`.
   - `move`: breakArea -> `moveBreak` (-a); other fixture -> today's `moveHq` flow with `DecorPlaceMode.startFixtureMove(id, fixtureSpot(plot, id), …)` and `open(id)` on moved/cancel/keyQ.
   - `ChildAdded` filter and `fixedPart`: use `LayoutView.fixtureId(child.Name) ~= nil` instead of `isHqGroupModel`/BreakArea checks.
   - Header comment: replace the CM2-32/33b "hq" lines with one CM2-LAYOUTFREE-b2 line.
4. Studio hooks keep their syntax; `layout select Checkout2`, `layout pick Netting` etc. work through `findModel`.
5. `git diff --stat src/server` empty.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| LayoutView_Test | `fixtureId maps plot children (CM2-LAYOUTFREE-a)` (rewrite) | the six names -> ids; Decor, ReceivingBays, "" -> nil; `fixtureModelName` inverts each |
| LayoutView_Test | `canPutAway refuses fixtures (CM2-LAYOUTFREE-a)` (rewrite) | every FIXTURE_ORDER id false; "p1" true |
| LayoutView_Test | `titleKey names each fixture` | Stand layoutHqTitle; Checkout3 (layoutCheckoutTitle, 3); Netting landNetTitle; breakArea breakAreaTitle |
| Localization_Test | (existing parity and KID3 word checks) | pass with the new keys |
Expected count: base count + 1 (b1 + a base: 1850).

## Playtest (Studio, via playtester)
Smoke run plus, after runner step `106 FIXTURE_MOVE` with ServerStorage `PlaytestHoldLayout` (HQ 2, both counters built, electric or manual machine). Desktop first, then phone 666x374 (touch), then gamepad.
1. Open layout mode. Hint reads "Click anything to move it, then Done." (phone: "Tap anything …").
2. Click the HQ -> header "Headquarters"; only `StarterSalesTent` outlined; Move -> ghost `FixtureGhost_Stand` only, counters not faded; place on a free spot -> HQ moves, both counters stay.
3. Click checkout counter 2 -> header "Checkout 2"; Turn -> `FixtureCheckout2Yaw` +90 within 2 s, counter turns, HQ and counter 1 unchanged; Move it next to the gate -> red ghost, "stockKeepClear" reason.
4. Click the netting machine -> header "Netting Machine"; Move -> two plates (`FixtureGhost_Netting`, `FixtureGhost_NettingBrowse`); onto the bays -> red; to a free spot outside the yard -> machine moves; a netted order still reaches the counter.
5. With a tree in the input rack (`netBusy` test command or a Drop): Turn the machine -> "Wait until the machine is free".
6. Click the Loading Bay -> nothing selected, fixed reason; click the break area -> -a behaviour unchanged.
7. Phone 666x374: steps 2-4 by tap; header "Checkout 2" fits; drag does not select.
8. Gamepad: the Layout tile stays hidden (R6).

## Acceptance
- `lune run tools/check.luau` PASS (count above).
- Every fixture is selectable alone with mouse and touch; Move and Turn change only that fixture; decor behaviour unchanged; the Loading Bay is never selectable.
- Refusals show the mapped sentence; nothing moves without a server ok.
- New/changed strings in en and de, within KID3 limits.

## Out of scope
Server rules (b1); display trees (not movable, b1 "Decisions"); gamepad layout cursor (CM2-GAMEPAD2).

## Amendment 1 (2026-12-06, after implementation on wip/CM2-LAYOUTFREE-b)
**A1.1 Move toast.** Every fixture move (Stand, checkouts, Netting) shows the existing neutral key `layoutMovedToast` ("Moved!" / "Verschoben!"), as decor moves already do. No new keys.
| File | Delta |
|---|---|
| src/client/DecorPlaceMode.lua (~l.555) | in the ok branch, `current.fixtureId ~= nil` and `moving` both `exit("moved")` then `showToast(UiKit.localized("layoutMovedToast"), false)` (merge the two branches into one `if current.fixtureId ~= nil or moving then`) |
| src/shared/Localization.lua | delete `hqMovedToast` from en and de (no Winter override exists); grep must show no other user |
| tests/studio/Cases/Localization_Test.lua (`hq move keys`, ~l.1011) | delete the `hqMovedToast` row; add row `layoutMovedToast = { "Moved!", "Verschoben!" }` |
Test count unchanged by A1.1.

**A1.2 Playtest step comment.** Add to "Files": `tests/studio/Playtest/Steps/HqMove.lua` | Change | l.17 comment `layout select hq` -> `layout select Stand`. No runner command text elsewhere says "hq" for selection (grep `layout select` in tests/ and src/ shows only this line); `LandTab` `section = "hq"` is unrelated and stays.

**A1.3 Expected count.** Replace "Expected count: base count + 1 (b1 + a base: 1850)" with: **1858** (HEAD with b1 = 1857, b2 adds `titleKey names each fixture`). Acceptance "count above" means 1858.

**A1.4 Implementer decisions (accepted).**
- `LayoutMode` uses the exported `DecorPlaceMode.FIXTURE_ERROR_KEYS` instead of its own `HQ_ERROR_KEYS`: accepted (one map, no drift).
- `LayoutView.titleKey` returns `"layoutTitle", nil` for a non-fixture id: accepted (header falls back to "Layout").
- `buildFixtureGhost` adds a hidden stand-in plate when a fixture has no member box: accepted as a defensive guard; it must stay hidden (Transparency 1) and never colour or block.
- Private names `fixtureSpot`, `turnFixture`, `moveFixture`, `renderFixture`, `fadeFixture`: accepted (rule 3 minor detail).
