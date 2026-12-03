# CM2-OWNEDART — Picture for every "Owned" state

Planner `planner`; implementer `implementer-high`; playtester; reviewer. Pipeline `cm2-task`.
Everything is decided; if something is missing, the implementer stops and reports.

## Goal
Every owned state (shop "Owned", event shop "Bought", Cocoa Machine "Yours!") shows the owner's green `art_btn_owned` 9-slice with the localized word over it, and owned shop cards show the `art_badge_owned` check at the picture's top-right. While an art piece is not uploaded or not loaded, today's look stays.

## Source of truth
Backlog CM2-OWNEDART, PC-36/PC-37; `docs/art/OWNER_UI_PROMPTS.md` Batch 12; DECISION_LOG 2026-12-03 "Owned" picture. Art cut already committed in 86b669e (manifest: `art_btn_owned` 150x50, slice px (100,60,500,140); `art_badge_owned` 64x64).

## Implementer tier
Tier: M. Reason: client UI across UiStyle, UiKit, UiTheme and three panels plus a readiness listener; no save, money, remote or schema change.

## Skill checks
- roblox-gui: owned buttons keep height `UiTheme.MinTouch` (44 px); the word stays readable on green (Cream text with the dark TextOutline); badge never covers the button or the card name.
- roblox-gui: the badge ImageLabel is `Active = false`, `Interactable = false`, ZIndex above the picture art, `ScaleType.Fit`; it must not change card size or layout.
- roblox-localization: no new player text; only existing keys.
- roblox-luau-types: `--!strict` stays; new SkinState field typed `ownedArt: boolean?`.
- roblox-tooling: never hand-edit `generate` output.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiAssets.lua` | Change (generated) | `art_btn_owned`, `art_badge_owned` rows |
| `tools/ui/lib/Pipeline.luau` | Change | add both names to `ART_NAMES` |
| `tests/tools/ui_assets.luau` | Change | `requiredNames` count +2 |
| `src/shared/UiStyle.lua` | Change | kind `"owned"`, `skinText`, `skinOutlined` |
| `src/shared/UiTheme.lua` | Change | `ArtSkins.btn_owned` |
| `src/client/UiKit.lua` | Change | pass `ownedArt`, readiness listener, proxy text/outline |
| `src/shared/ShopView.lua` | Change | badge layout values |
| `src/client/ShopPanel.client.lua` | Change | owned kind, badge, no ribbon on owned grid cards |
| `src/client/EventShopPanel.lua` | Change | owned kind on bought rows |
| `src/client/DecorShopPanel.lua` | Change | Cocoa "Yours!" on the button with owned kind |
| `tests/studio/Cases/UiStyle_Test.lua`, `UiTheme_Test.lua`, `UiAssets_Test.lua` | Change | tests |

## Data and config
- `UiTheme.ArtSkins.btn_owned = "art_btn_owned"`, no `SkinFallback` entry.
- `ShopView.Layout`: `ownedBadge = 28`, `compactOwnedBadge = 20`, `ownedBadgeInset = 3` (PROVISIONAL).
- No new string keys, no server, schema or remote change.

## Steps
1. **Generate (first code step, own commit).** `git pull`; run `lune run tools/ui/ui_assets.luau generate`. Commit only `src/shared/UiAssets.lua` (plus `assets/ui/uploads.json` if the owner upload left it changed), title `art: UiAssets generated after PC-37 upload (CM2-OWNEDART, CM2-DECOPICS)`. **One generate commit serves CM2-OWNEDART and CM2-DECOPICS step (2): whichever task runs first commits it; the second reruns `generate` and commits only if the file differs.** If `art_btn_owned` or `art_badge_owned` still has `id = 0`, continue: the code below falls back; note the missing key in the report and in PROGRESS (Studio check (c) then waits for the upload).
2. `Pipeline.luau`: append `"art_btn_owned"`, `"art_badge_owned"` to `ART_NAMES` after `"art_settings_sound"`. `tests/tools/ui_assets.luau` "art pieces are required": raise the `eq(#names, N)` value by 2 from whatever it is at that moment (136 today; CM2-DECOPICS may change it too).
3. `UiStyle.lua`:
   - `SkinState` gets `ownedArt: boolean?`.
   - `buttonSkin`: new first rule, before `disabled`: `if state.kind == "owned" and state.ownedArt == true then return "btn_owned" end`. Otherwise kind `"owned"` falls through to the existing rules unchanged (that is today's piece: Gold → nil flat, Sand → `btn_secondary`, disabled → `btn_disabled`).
   - `function UiStyle.skinText(piece: string?): string?` → `"Muted"` for `btn_disabled`, `"Cream"` for `btn_owned`, else nil.
   - `function UiStyle.skinOutlined(fill: string?, piece: string): boolean` → `piece == "btn_owned" or (fill ~= nil and UiStyle.outlined(fill) and piece ~= "btn_disabled")`.
4. `UiTheme.lua`: the `ArtSkins` entry above. `pieceLip("btn_owned")` already gives the lip (prefix `btn_`).
5. `UiKit.lua`:
   - `refreshButtonSkin`: add `ownedArt = UiSkins.ready("btn_owned")` to the state table.
   - `proxyTextColor`: `local name = UiStyle.skinText(record.piece); return if name ~= nil then colors[name] else target.TextColor3`.
   - `applySkin` outline line (today `outlined = name ~= nil and UiStyle.outlined(name) and piece ~= "btn_disabled"`): `outlined = UiStyle.skinOutlined(name, piece)`.
   - New weak-key table `ownedWatch` (`setmetatable({}, { __mode = "k" })`). `UiKit.setButtonKind`: after setting the attribute, if `kind == "owned"` and `ownedWatch[button] == nil`, set it true and `UiSkins.onReady(function() if button.Parent ~= nil then refreshButtonSkin(button) end end, button)`. (late art load and `skinsretry` re-skin the button).
6. `ShopPanel.client.lua`:
   - `addAction`: in the `state == "Owned"` branch keep text and GOLD; after the button is built, `if state == "Owned" then UiKit.setButtonKind(action, "owned") end`.
   - New `local function addOwnedBadge(picture: GuiObject, compact: boolean)`: return at once if `UiAssets.Pieces.art_badge_owned == nil`. ImageLabel `OwnedBadge`: BackgroundTransparency 1, BorderSizePixel 0, Active false, Interactable false, ScaleType Fit, ZIndex 6, AnchorPoint (1,0), Position `UDim2.new(1, -inset, 0, inset)`, Size `fromOffset(s, s)` with `s` = `compactOwnedBadge` or `ownedBadge`, `inset` = `ownedBadgeInset`; Visible false; parent `picture`. `paint()`: `content = UiSkins.content("art_badge_owned")`; `Visible = content ~= nil`; `Image = content or ""`. Call `paint()` and `UiSkins.onReady(paint, badge)`.
   - `buildCard`: ribbon only when `badge ~= nil and entry.state ~= "Owned"` (owned grid cards drop the ribbon, the badge takes that corner; the `Badge` attribute stays). If `entry.state == "Owned"`, `addOwnedBadge(picture, compact)` after `fillPicture`.
   - `buildHero`: if `entry.state == "Owned"`, `addOwnedBadge(picture, compact)` after `fillPicture`; the hero ribbon stays (it sits on the card corner, not the picture).
7. `EventShopPanel.lua` row loop: add `local owned = false`; in the `bought >= limit` branch set `owned = true` (text and SAND unchanged); after `textButton(row, "BuyButton", …)`: `if owned then UiKit.setButtonKind(button, "owned") end`.
8. `DecorShopPanel.lua` Cocoa block in `renderCells`: `owned.Text = ""`; `button.Text = localized(if isOwned then "cocoaOwned" else "shopBuy")`; `UiKit.setButtonKind(button, if isOwned then "owned" else nil)` before `UiKit.setEnabled(...)`. Enabled logic unchanged (owned stays disabled). Decor rows unchanged ("Own: N" is a count).
9. `docs/PROGRESS.md` entry with test counts, which art ids were non-zero, Studio status.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `UiStyle_Test.lua` | `owned button skin` (new) | kind owned + `ownedArt = true` → `"btn_owned"` for Gold, Sand and `disabled = true`; `ownedArt = false` or nil (art missing) → Gold nil, Sand `"btn_secondary"`, disabled `"btn_disabled"`; fill Primary without kind still `"btn_primary"` with `ownedArt = true` |
| `UiStyle_Test.lua` | `skin text and outline` (new) | `skinText("btn_owned") == "Cream"`, `skinText("btn_disabled") == "Muted"`, `skinText("btn_primary") == nil`; `skinOutlined("Gold","btn_owned")` true, `("Primary","btn_primary")` true, `("Primary","btn_disabled")` false, `("Sand","btn_secondary")` false |
| `UiTheme_Test.lua` | `skinPieces` (extend) | `skinPieces("btn_owned")` → `"art_btn_owned", "btn_owned"` |
| `UiAssets_Test.lua` | `owned art pieces` (new) | `art_btn_owned` size {150,50}, slice {100,60,500,140}, tint false; `art_badge_owned` size {64,64}, no slice; both pass with id 0 too |
| `tests/tools/ui_assets.luau` | `art pieces are required` | count +2 |

## Playtest (Studio, via playtester)
Run with the art uploaded (both ids non-zero); else run only P5 and record P1-P4 as waiting for PC-37. Player R, test save.
1. P1 desktop 1564x730: if needed `shopReceipt {userId, productKey = "StarterPack", purchaseId = "pt-owned-<clock>"}` and `shopPasses {userId, passes = {"PassCashX2"}}`; open the shop. Starter hero and Cash x2 card: `Action` has a `Skin` ImageLabel with the `art_btn_owned` image, text "Owned" readable (cream, outlined); `Picture.OwnedBadge` visible at top-right; the Cash x2 card has no `Ribbon`; buyable cards unchanged.
2. P2: as `Steps/Events.lua` (`eventNow` NOV_28_NOON, `Event.Buy` an item up to its limit); open the event shop: that row's `BuyButton` shows the green skin with "Bought"; other rows unchanged. Afterwards `eventReset` and `eventNow {clear = true}`.
3. P3: `cocoaOwned {owned = true}`; open the decor shop: Cocoa cell `BuyButton` green with "Yours!", `Owned` label empty; `cocoaOwned {owned = false}` → button "Buy" with today's look. Leave it false.
4. P4: StudioUiHook `skinsretry` with the shop open → owned buttons return to today's look (brown Gold, no badge), and to the art after the retry loads.
5. P5 phone (Studio device emulator 844x390): P1 and P3 again; badge 20 px and not covering the name; word fits in the button. F9: no `[UiSkins] … failed` line naming the two pieces.

## Acceptance
- `lune run tools/check.luau` PASS (expected `<prior>+3 / <prior>+3`, prior 1468 unless CM2-50FIX changed it); `lune run tools/ui/ui_assets.luau check` PASS; `lune run tests/tools/ui_scan.luau` 0 findings.
- Backlog (a)-(d) as above; (e) phone also stays in the RC10 phone check (8).
- No key, server, remote or schema change.

## Out of scope
`decorOwned` "Own: N", `landNetOwned`, Land "Maxed", error toasts `shopErrorOwned`/`landErrorOwned`; using `art_btn_green` anywhere; DECOPICS steps (3)-(4).

## Amendment 1 (2026-12-03): `art skins` exception for `btn_owned`
Keep the implementer's test-only exception; do not add `SkinFallback.btn_owned`. A fallback to `btn_secondary` would make `UiSkins.ready("btn_owned")` true on the secondary piece without the owned art, so Gold owned buttons would switch to the Sand piece and lose today's look. The missing-art fallback stays in `state.ownedArt` (step 3).
Make the exception explicit and narrow in `UiAssets_Test.lua` `art skins`:
- Above the loop: `local NO_V2_FALLBACK = { btn_owned = true } -- CM2-OWNEDART: art-only skin; missing art keeps today's piece via state.ownedArt, not a chain`.
- The assertion becomes `expect.equal(reached or NO_V2_FALLBACK[name] == true, true, name)`.
- In the same test, for each name in `NO_V2_FALLBACK`: `expect.equal(UiTheme.SkinFallback[name], nil, name)` and `expect.truthy(UiAssets.Pieces[UiTheme.ArtSkins[name]], name)`.
Test count is unchanged (assertions inside an existing test).
