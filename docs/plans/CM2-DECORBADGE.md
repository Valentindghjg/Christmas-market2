# CM2-DECORBADGE — Cooler "+X% customers" badge

Written by: `planner` (Opus 5.5). Everything is decided; if something is missing, the implementer stops and reports.

## Goal
The "+X% customers" badge on decor shop and decor crate cells becomes a glowing, gently pulsing gold pill with bold outlined text, readable on 120 px phone cells. It shows the owner's picture by itself once `art_decor_badge` is uploaded (CM2-DECORBADGE-ART).

## Source of truth
Owner 2026-12-05 ~01:35; `docs/plans/CM2-DECORECON-a.md` step 5 and Amendment 1 (badge at the picture's bottom edge, Limited pill top-left stays).

## Implementer tier
Tier: S. Reason: client look of one existing widget with existing assets and theme tokens; no server, remote, save or money change.

## Skill checks
- gui: badge stays inside the picture area (no layout shift); check it against the Limited pill on desktop (168 px) and compact (120 px) cells; text scales down, never clips.
- gui: no colour-only meaning (number plus word stay); pulse off when `GuiService.ReducedMotionEnabled`.
- gui: per-cell cleanup: cancel the pulse tween when the badge is destroyed (`Destroying`).
- localization: no new string; text only from `decorCustomersBadge`.
- luau-core: the `if` expression, not `and/or`, in the skin pick.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `UiTheme.DecorBadge` and `UiTheme.decorBadgeSkin`, after `UiTheme.DecorShopGrid` |
| `src/client/DecorBadge.lua` | Change | new badge build |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 2 tests |

## Data and config (PROVISIONAL look values)
```lua
UiTheme.DecorBadge = { -- CM2-DECORBADGE
	height = 30, inset = 6, bottomGap = 4, glowPad = 4, glowTransparency = 0.55,
	pulseScale = 1.05, pulseTime = 1.2, maxText = 18, minText = 10,
	outline = 2, textStroke = 1.5, artKey = "art_decor_badge", frameSkin = "btn_primary",
}
-- The skin for the badge plate: the owner's picture once it is ready, else the gold button skin.
function UiTheme.decorBadgeSkin(artReady: boolean): string
	return if artReady then UiTheme.DecorBadge.artKey else UiTheme.DecorBadge.frameSkin
end
```
`btn_primary` resolves to `art_btn_gold` (ArtSkins), then the v2 piece, then the flat look. `art_decor_badge` is NOT added to `ArtSkins` (UiAssets_Test "art skins" requires every ArtSkins value in `UiAssets.Pieces`).

## Steps
1. `UiTheme.lua`: add the block above.
2. `DecorBadge.lua`: `DecorBadge.attach(cell: Frame, id: string): Frame?` (return type changes; callers ignore it). Same `pct <= 0` → nil. Reuse: an existing child `CustomersBadge` that is a Frame → set its child `Text`.Text, return it. Build (B = `UiTheme.DecorBadge`, z = `cell.ZIndex`):
   - `CustomersBadge` Frame: `BackgroundTransparency = 1`, `AnchorPoint (0,1)`, `Position = UDim2.new(0, B.inset, UiTheme.DecorShopGrid.pictureShare, -B.bottomGap)`, `Size = UDim2.new(1, -2*B.inset, 0, B.height)`, ZIndex z+3; child `UIScale` named `Pulse`.
   - `Glow` Frame: AnchorPoint (0.5,0.5), Position scale (0.5,0.5), `Size = UDim2.new(1, 2*B.glowPad, 1, 2*B.glowPad)`, `BackgroundColor3 = UiKit.Colors.TabGold`, `BackgroundTransparency = B.glowTransparency`, `UICorner` `UDim.new(0.5, 0)`, ZIndex z+3.
   - `Plate` Frame: full size, `BackgroundColor3 = UiKit.Colors.TabGold`, ZIndex z+4; `UICorner` `UDim.new(0.5, 0)`; `UIStroke` named `Outline` (Color `PlaqueStroke`, Thickness `B.outline`, ApplyStrokeMode Border); `UIGradient` named `Shade` (Rotation 90, Color TabGold → Primary). These two names make UiKit hide them while a skin shows (`setFlatLook`).
   - Skin: `UiKit.skin(plate, UiTheme.decorBadgeSkin(UiSkins.content(B.artKey) ~= nil))`, and the same call again in `UiSkins.onReady(fn, plate)`. Require `UiSkins` via `script.Parent:WaitForChild("UiSkins")`.
   - `Text` TextLabel: `UiKit.label(badge, "Text", text, UiTheme.TextSize.Chip)`, full size, `TextColor3 = Colors.Snow`, `TextXAlignment` Center, `TextScaled = true`, `UITextSizeConstraint` (Max `B.maxText`, Min `B.minText`), `UIStroke` named `TextStroke` (Color `PlaqueStroke`, Thickness `B.textStroke`), ZIndex z+5, `UiKit.setIcon(text, "team", "left")`.
   - Pulse: unless reduced motion (copy `reducedMotion()` from `ShopPanel.client.lua` 231-236), `TweenService:Create(pulse, TweenInfo.new(B.pulseTime, Sine, InOut, -1, true), {Scale = B.pulseScale})`:Play(); `badge.Destroying:Once(function() tween:Cancel() end)`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test.lua | `decor badge skin pick` | `decorBadgeSkin(true) == "art_decor_badge"`, `decorBadgeSkin(false) == "btn_primary"`, `ArtSkins.btn_primary == "art_btn_gold"` |
| UiTheme_Test.lua | `decor badge fits under the Limited pill` | for cell in {cell, compactCell}: picture = (cell+64)*pictureShare; top = picture − bottomGap − height − glowPad > 24 + 4 (pill bottom + gap); width cell−2*inset ≥ 100 |

## Playtest (Studio, via playtester)
Smoke run plus:
1. Desktop 1564x730: open the decor shop (as step 91) → each cell shows the gold pill "+N% customers", text white with dark outline, gentle pulse; screenshot.
2. Decorate crate with an Advent item (as step 100) → badge at the picture bottom, red Limited pill top-left, no overlap (read `AbsolutePosition`/`AbsoluteSize` of `LimitedTag` and `CustomersBadge.Glow`: no intersection); screenshot.
3. Phone emulator 844x390 (compact): text readable, not clipped (`Text.TextBounds.X` ≤ `Text.AbsoluteSize.X`), no overlap; screenshot if the tool renders it, else BLOCKED and into the RC10 phone check (8).

## Acceptance
- `lune run tools/check.luau` PASS, tests 1550/1550 (1548 + 2); `ui_assets.luau check` ok.
- Playtest 1-3 PASS; no new string; client only.
- Reviewer: replace "green" by "gold" in the RC10 live check (8) DECORECON-a item.

## Out of scope
Cutting and uploading the owner's picture (CM2-DECORBADGE-ART after PC-46); badges elsewhere.
