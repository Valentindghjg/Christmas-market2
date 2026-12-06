# CM2-HOTFIX1-B — VIP window, button art, Lot Manager tabs, electric netting

`planner` 2026-12-06 (B + C), `planner-high` 2026-12-06 (V + N). Second stage of the hotfix (base-chat final split; after CM2-HOTFIX1-A is merged). Branch `wip/CM2-HOTFIX1-B` from `main` after A's merge; merge after Studio PASS. No schema change, no new product, no new remote or action. Order: (4) VIP window, (5) buttons, (6) Lot Manager tabs, (7) electric netting. Build B first (V uses its "go" kind).

## Goal
(V) One "VIP guest" prompt opens a small VIP window (Let him shop / Send away). (B) Pick, Start, New save, active tab, "Let's go!", "Come back tomorrow!" OK/Open saves wear existing owner button art. (C) Lot Manager tabs: icon ~45 px, text up to 30 px on PC; phone fits. (N) On the electric netting machine the tree passes lying, trunk first, as on level 1.

## Source of truth
Owner live findings 2026-12-06 (2), scope additions 1, 2, 3 and 6, base-chat rulings (Q1: "Send away" enabled at once, no countdown, unpaid VIP only); backlog 54i/54k; `docs/art/OWNER_UI_PROMPTS.md` Batches 22-23 (art later, CM2-ART22).

## Implementer tier
Tier: L (whole plan). Reason: V moves the Robux VIP purchase entry from a server ProximityPrompt to the client `Shop.Prompt` request. Per part: V = L, N = M (cause found, display only), B = M, C = M.

## Decisions (V, N)
- **Q1 (base chat):** "Send away" is enabled as soon as the window opens; no countdown. The prompt exists only while the unpaid VIP waits (`VipWaiting`); a paid VIP gets `VipPaid` from the server as today.
- **Q2: reuse `Shop.Prompt {productKey = "VipGuest"}`; no new action.** It is already accepted today (`ShopConfig.isKey`), rate-limited (Shop bucket) and checked by `_eligible`: active company available, `vipPromptable(activeCompanyId(buyer))` (that save's unpaid VIP waits, pending 0). The old plot check only filtered *who pressed the world prompt*; the purchase target was and stays the buyer's own active company (receipt `_process` grants to `info.PlayerId`'s active save). A visitor can therefore only ever buy his own waiting VIP; no gap. Receipt path, idempotency (purchase ID ledger, `_inFlight`) and CM2-VIPID unchanged. The client window additionally opens only on the player's own plot (UX, not authority).
- **N cause:** `WorldService.syncMachineTrees` builds `MachineTree` upright at `PathIn` (`buildTree(..., at, 0)`), and `NettingFx.moveTree` only translates the rest pivot (`rest + (PathOut - PathIn) * alpha`), so the tree slides upright. The manual slide (level 1, and NETSELF at the electric) lies via `lookAt(flow) * Angles(90°)`. Not an HQ-move problem: PathIn/PathOut are world attachments that turn with the machine. Fix: pose the `MachineTree` lying every frame from the attachments (move-proof; no cached world pose).

## Skill checks
- gui: existing `UiAssets` art only, flat until `UiSkins.ready`; phone reflows, nothing overflows; a button is not an authority boundary.
- input: prompt keys E / ButtonX / tap; window via `UiKit.window` (gamepad entry control, B closes); B + C prompt/gamepad paths unchanged.
- localization: player text only through `Localization` keys (en + de); no new strings in B + C. luau: `--!strict`.
- monetization: the client only *requests* a prompt; the server prompts (`_dep("prompt")`) and grants only in the receipt handler; `PromptProductPurchaseFinished` is not used as confirmation.
- security/networking: no new remote/action; `Shop.Prompt` and `Vip.Dismiss` keep their validation, rate limits and server-side state checks; a forged window press can only reach existing refusals.

## Files
| File | Change |
|---|---|
| `src/server/Services/CustomerNpcWorld.lua` | V: one prompt, no Triggered, no `_onVipPrompt` |
| `src/server/main.server.lua` | V: remove `onVipPrompt` (l.182-183 local, l.192-194 dep, l.1589-1599 function) |
| `src/client/VipWindow.lua` (new ModuleScript) | V: the dialog |
| `src/client/WorldLabels.client.lua` | V: open the window; prompt localization; Vip.Dismiss handler moves to VipWindow |
| `src/shared/Localization.lua` | V: 4 keys en + de |
| `src/shared/UiStyle.lua` | B: kinds "go" and "gold" |
| `src/shared/UiTheme.lua` | B: `ArtSkins.btn_go`; C: `managerLayout` `tabIcon`, `tabText`; V: `Dialogs.Vip`, PendingArt/IconFallback |
| `src/client/UiKit.lua` | B: `goArt`, late-ready watch; C: `IconSize` attribute |
| `src/client/PlotPicker.lua`, `SavePanel.lua`, `ReturnPanel.lua` | B: set the kinds |
| `src/client/LotManager.lua` | C: tab icon size, text max |
| `src/client/NettingFx.client.lua` | N: lying machine tree |
| `tests/studio/Cases/UiStyle_Test.lua`, `UiTheme_Test.lua`, `tests/headless/run.luau` | cases |
| `tests/studio/Playtest/Steps/Shop.lua`, `docs/TEST_PLAN.md` (step 102 (e)), `docs/MODEL_INTEGRATION.md` (NET4 bullet) | V, N |

## Steps
**Part V (VIP window):**
1. `CustomerNpcWorld:showVipPrompt`: keep the cleanup (destroy `VipPrompt`, a leftover `VipDismissPrompt`, the badge). When on, create only `VipPrompt`: `ActionText = Localization.get("en", "vipPromptTalk")`, `ObjectText = Localization.get("en", "vipWindowTitle")`, `KeyboardKeyCode = E`, `GamepadKeyCode = ButtonX`, `HoldDuration = 0`, distance `VipGuest.PromptDistance`, `RequiresLineOfSight = false`, attributes `PromptKind = "VipGuest"`, `PlotId = plotId`; **no `Triggered` connection**. Delete the dismiss-prompt creation, `self._onVipPrompt` and the deps comment; `new(deps)` keeps its parameter (ignored). Badge unchanged.
2. `main.server.lua`: `CustomerNpcWorld.new()` without `onVipPrompt`; delete the `onVipPrompt` local and function.
3. Localization (en / de): `vipPromptTalk` "Talk" / "Ansprechen"; `vipWindowTitle` "VIP guest" / "VIP-Gast"; `vipWindowPays` "Pays %dx for a tree" / "Zahlt %dx für einen Baum"; `vipWindowShop` "Let him shop · %d Robux" / "Einkaufen lassen · %d Robux". Reused: `vipSendAwayAction`, `vipSentAway`, `vipGone`, `vipPaidStays`, `saveErrorRateLimited`, `shopErrorBusy`, `shopErrorNoSave`, `shopErrorComingSoon`, `shopErrorUnavailable`, `closeGlyph`. Old `vipPromptAction`/`vipPromptObject`/`vipSendAwayObject` stay (unused, no removal in a hotfix).
4. UiTheme: `Dialogs.Vip = { plaque = true, listTop = 40, footerHeight = 52, minList = 96, maxWidth = 440, maxHeight = 300, widthScale = 0.92, heightScale = 0.86, compactMaxHeight = 220 }`; `PendingArt.vipportrait = "art_vip_portrait"`, `vipshop = "art_vip_shop"`, `vipsendaway = "art_vip_send_away"`; `IconFallback.vipportrait = "employees"`, `vipshop = "shop"`, `vipsendaway = "chevronleft"` (next to the CM2-LIVEFIX1 radio block). No ART_NAMES/manifest entry.
5. `src/client/VipWindow.lua`, built like `ReturnPanel` (structure) and `CommunityPopup` (close): `UiKit.screenGui("VipUI", 14)`; Frame `VipPanel` (`UiKit.window`, padding 12); `Title` label 22 (`vipWindowTitle`, `UiKit.headerBand(title, nil, "center")`); `List` ScrollingFrame with `Portrait` (empty TextLabel, height 72, `UiKit.setIcon(portrait, "vipportrait", "top")`) and `Pays` (`localizedFormat("vipWindowPays", GameConfig.VipGuest.PriceMultiplier)`, `TextSize.Body`); `Footer` with `Shop` (`UiKit.button`, gold, `setButtonKind("go")`, `setIcon("vipshop", "left")`, placed left half) and `SendAway` (cream, `setIcon("vipsendaway", "left")`, text `vipSendAwayAction`, right half); `Close` (`closeGlyph`, kind "close", icon "close", `UiKit.cornerClose`); `UiKit.bindDialog(gui, {frame, list, footer, rightHeader = title}, UiTheme.Dialogs.Vip)`; `MODAL_ID = "Vip"`.
   API: `VipWindow.open(prompt: ProximityPrompt, toast: (text: string, isError: boolean) -> ())`, `VipWindow.close()`.
   - `open`: `plotId = prompt:GetAttribute("PlotId")`; return unless a string equal to `LocalPlayer:GetAttribute("PlotId")`. Same prompt already open: return. `UiKit.claimModal(MODAL_ID, close)`; remember prompt; connect `prompt.Destroying` and `prompt.AncestryChanged` (parent nil) → `close()` (disconnect on close). Shop text `localizedFormat("vipWindowShop", ShopConfig.byKey("VipGuest").price)` (0 when nil). Both buttons active at once (Q1). `VipPanel.Visible = true`.
   - `close`: hide, disconnect, `UiKit.releaseModal(MODAL_ID)`, forget the prompt.
   - Shop (in-flight guard): `UiKit.request(ShopAction, "Shop.Prompt", { productKey = "VipGuest" })`; ok → `close()` (the Roblox dialog takes over; grant only by receipt). Else toast (error) by code: `VipGone` → `vipGone` and close; `RateLimited` → `shopErrorBusy`; `NoActiveSave` → `shopErrorNoSave`; `ComingSoon` → `shopErrorComingSoon`; other → `shopErrorUnavailable`.
   - SendAway (in-flight guard): `UiKit.request(BusinessAction, "Vip.Dismiss", { plotId })`; ok → toast `vipSentAway`, close; `Forbidden` → close silently; else the existing map (`VipPaid` → `vipPaidStays`, `RateLimited` → `saveErrorRateLimited`, `VipGone`/other → `vipGone`) and close on `VipGone`.
   - Never calls `MarketplaceService`.
6. WorldLabels: replace the `VipDismiss` `PromptTriggered` handler with: `PromptKind == "VipGuest"` and `player == LocalPlayer` → `VipWindow.open(prompt, showToast)`. `localizePrompt`: `kind == "VipGuest"` → ActionText `vipPromptTalk`, ObjectText `vipWindowTitle`. Remove `VIP_DISMISS_ERROR_KEYS` and `vipDismissInFlight` (moved).

**Part B (buttons, existing art only):**
7. UiTheme `ArtSkins`: add `btn_go = "art_btn_green"` (no `SkinFallback`).
8. UiStyle: `SkinState.goArt: boolean?`; in `buttonSkin` after the `disabled` branch and before `close`: `kind == "go"` → `"btn_go"` if `state.goArt == true` else `nil` (flat fill stays); `kind == "gold"` → `"btn_primary"` (pressed: `"btn_primary_pressed"`). `skinText("btn_go") = "Cream"`; `skinOutlined` true for `"btn_go"`.
9. UiKit `refreshButtonSkin`: `goArt = UiSkins.ready("btn_go")`; `setButtonKind`: late-ready watch for `"owned"` or `"go"`.
10. `UiKit.setButtonKind(button, kind)` right after creation: **go** = PlotPicker `Pick` (l.492), SavePanel card `Start` (528), `firstStart` (792), ReturnPanel `Go` ("Let's go!"); **gold** = SavePanel `NewSave` (789), ReturnPanel `OpenSaves`, `Ok` ("Come back tomorrow!"); SavePanel size tab (610, each `setFill`): `if active then "go" else nil`. Cream/red buttons unchanged; disabled keeps `btn_disabled`. Settles CM2-POLISH-2 (17).

**Part C (Lot Manager tabs, after Part B):**
11. UiTheme: `ManagerLayout` gains `tabIcon: number` and `tabText: number`. In `managerLayout`: desktop `tabIcon = math.clamp(math.floor(tileHeight * 0.38), 24, 46)`, `tabText = math.clamp(math.floor(tileHeight * 0.25), UiTheme.TextSize.Title, 30)`; compact (phone) `tabIcon = math.min(28, tileWidth - 16, tileHeight - 16)`, `tabText = UiTheme.TextSize.Title` (unused, icon-only). (1920x1080, tile 240x120: 45 / 30.)
12. UiKit `layoutIcon`: a number attribute `IconSize` overrides `size`; `bindIcon` relayouts on its change; `clearIcon` clears it.
13. LotManager (~l.358), per tab before `setIcon`: `SetAttribute("IconSize", layout.tabIcon)`. Desktop: `TextScaled`/`TextWrapped` true and one child `UITextSizeConstraint` `TabTextMax` (Max `layout.tabText`, Min 14) instead of `TextSize = Title`. Compact: `TextScaled` false, `TabTextMax` destroyed.

**Part N (electric netting, display only, `NettingFx.client.lua`):**
14. Local `lyingRotation(flow: Vector3): CFrame = CFrame.lookAt(Vector3.zero, flow) * CFrame.Angles(math.rad(90), 0, 0)`; `stepSlide` uses it instead of its inline rotation (same result).
15. Replace `treeRest`/`moveTree` with `treeShape: { [Model]: { length: number, centreOffset: Vector3 } }` (weak keys) and `poseMachineTree(machine, alpha): ()`: tree, `PathIn`, `PathOut` as today; `travel = PathOut.WorldPosition - PathIn.WorldPosition`, return if `travel.Magnitude <= 0`; `flow = travel.Unit`. Shape on first sight (server's upright pose): `boxFrame, boxSize = tree:GetBoundingBox()`, `length = boxSize.Y`, `centreOffset = tree:GetPivot():ToObjectSpace(boxFrame).Position`. If `NetSlide.isNetted(alpha)` and the tree has no `TreeNet`/`NetOverlay` child: `tree:PivotTo(CFrame.new(PathIn.WorldPosition) * CFrame.lookAt(Vector3.zero, flow))` (upright, so `addNet` sizes and stands the net along the trunk), then `NetLook.addNet(tree)`. Always last: `tree:PivotTo(CFrame.new(PathIn.WorldPosition + flow * NetSlide.travel(alpha, length, travel.Magnitude)) * lyingRotation(flow) * CFrame.new(-centreOffset))`.
16. RenderStepped: `poseMachineTree(machine, alpha)` replaces `moveTree` + `addNet`. Motor shake unchanged. Rack trees stay upright (not part of the finding). MODEL_INTEGRATION NET4 bullet: "CM2-HOTFIX1-B: the `MachineTree` passes lying, trunk first, posed each frame from PathIn/PathOut."

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| UiStyle_Test | `go and gold kinds` | go+goArt → `btn_go`; go alone → nil; go+disabled → `btn_disabled`; gold → `btn_primary` (pressed `_pressed`); `skinText("btn_go") == "Cream"` |
| UiTheme_Test | `Lot Manager tab icon and text size` | 1920x1080: `tabIcon` in [40, 48], `tabText` in [28, 32]; every desktop MATRIX size: `Icon.pad + tabIcon + Icon.gap + 60 <= tab.w` and `tabIcon + 8 <= tab.h`; every compact size: `tabIcon + 16 <= tab.w` and `tabIcon + 16 <= tab.h`, `tabIcon >= 16` |
| UiTheme_Test | `VIP window art and dialog` | `Dialogs.Vip` exists; PendingArt and IconFallback of `vipportrait`/`vipshop`/`vipsendaway` as step 4 (the generic `Dialogs` fit loops cover the layout) |
| run.luau | `vip > one prompt opens the VIP window (CM2-HOTFIX1-B)` | CustomerNpcWorld has `SetAttribute("PromptKind", "VipGuest")`, no `"VipDismiss"` PromptKind, no `_onVipPrompt`; main.server has no `onVipPrompt`; VipWindow has `"Shop.Prompt", { productKey = "VipGuest" }` and `"Vip.Dismiss"`, no `MarketplaceService`; WorldLabels has `VipWindow.open` |
| run.luau | `netting > electric tree passes lying (CM2-HOTFIX1-B)` | NettingFx contains `lyingRotation(flow)` at least twice and not `rest + (pathOut.WorldPosition - pathIn.WorldPosition) * alpha` |
Existing `MonetizationService_Test` "the VIP prompt needs a waiting VIP" already covers `Shop.Prompt` VipGuest (VipGone / ok / ComingSoon); keep it green. Localization en/de parity tests cover the new keys. Expected: baseline + 5.

## Playtest (Studio, desktop 1920x1080 and phone 666x374)
Now (purchase entry changed). Smoke run first, then full steps `102 VIP_GUEST` and `102r VIP_RECEIPT_RACE`. Step 102 (e) and the `Steps/Shop.lua` header change to: the waiting VIP has `VipPrompt` with `PromptKind == "VipGuest"` and **no** `VipDismissPrompt`; after `Vip.Dismiss` ok `VipPrompt` is gone (TEST_PLAN line too).
H4. VIP: `vipSpawn {paid = false}`; at the VIP exactly one prompt "Talk / VIP guest" (E). E opens the window: portrait (fallback glyph until Batch 23), "Pays 10x for a tree", green "Let him shop · 5 Robux", "Send away", X. "Let him shop" opens the Roblox purchase dialog for VipGuest (Studio test dialog; cancel it: nothing granted, VIP still waits). "Send away" at once: toast "The VIP guest leaves.", window closes, VIP walks out. A second VIP left for 60 s with the window open: window closes by itself. Gamepad (emulated): X opens, D-pad reaches both buttons, B closes. Phone 666x374: window fits, buttons tappable. Screenshots desktop + phone.
H6. Rejoin: Pick, Start, active tab green art; New save gold; "Let's go!" green, cream text readable; "Come back tomorrow!" OK gold. Screenshots desktop + phone 666x374.
H7. Lot Manager 1920x1080: tab icon ~45 px, text ~30 px, "Tree Supplier" fits (`TextFits`); phone 666x374: icons inside the tiles. Screenshots.
H8. Electric netting: HQ level 2 with the electric netter, drop a tree: through the cycle the `MachineTree` lies, trunk first along PathIn → PathOut, net appears at mid-cycle along the lying tree; again after turning/moving the HQ in layout mode (LAYOUTFREE-a): still lying along the flow. Screenshots mid-cycle before and after the turn.

## Acceptance
- `lune run tools/check.luau` CHECK PASS (baseline + 5); `ui_assets check` ok; console no errors.
- Smoke, 102, 102r, H4, H6-H8 PASS with screenshots; no new art id, product, remote, action or save field; VIP grant only via receipt (102 (b)/(c) cash deltas exact).

## Out of scope
CM2-HOTFIX1-A; Batch 22/23 art cut/upload (CM2-ART22); other screens (CM2-UISTYLEAUDIT); hiding the VIP prompt for visitors; rack tree orientation.

## Amendment 1 (2026-12-06, after implementation, CHECK PASS 1846/1846)
| # | Ruling |
|---|---|
| 1 | Confirmed: Winter override `vipWindowPays = "Pays %dx for an item"` in `src/shared/LocalizationWinter.lua`, matching Winter `vipBadge` (same pattern as CM2-HOTFIX1-A Amendment 1). H4 in the Winter season reads "Pays 10x for an item". |
| 2 | Accepted: `UiAssets_Test` NO_V2_FALLBACK gets `btn_go = true`; `UiTheme_Test` "phone boxes stay within the CM2-UI3 baseline" gets a Vip entry per phone at the current sizes (466/546/525/466/546 x 220). |
| 3 | Accepted: `CustomerNpcWorld.new(_deps)` rename and removed unused ShopConfig require; NettingFx copies `current.flow` into a local `flow`; Lot Manager TabTextMax constraint replaced instead of edited; VIP window Close button SAND fill (as CommunityPopup). |
