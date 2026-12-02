# CM2-VIBE4a — Cream style kit (tokens, fonts, states)

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`. Part 1 of 5 of CM2-VIBE4 (a kit → b icons → c HUD and rail → d placement bars → e windows); each part leaves the game shippable.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Every screen turns cream/beige with one caramel accent, Builder Sans, 1 px warm borders, soft shadows and clear hover, pressed, selected and disabled states, without moving a single box (all layout math and phone baselines stay).

## Source of truth
Backlog CM2-VIBE4 Accept (a), (b), (e), (f) (on `main` c60d6cc); DECISION_LOG 2026-11-28 "full UI redesign in cream/beige"; owner chat 2026-11-28 (no classic green/blue/red, not AI-looking). Supersedes the colour/font bullets of PRODUCT_SPEC "UI look" (step 7). Work only in worktree `.claude/worktrees/vibe4-ui`, branch `ui/vibe4`.

## Implementer tier
Tier: M. Reason: kit interaction logic (hover fill) plus token sweep across ~14 client files and two test files; no saves, money or remotes.

## Skill checks
- gui: change look only; every box comes from `UiTheme` layout math; no new overlap; `probe` 0 problems.
- gui: disabled and selected states must not rely on colour alone (selected keeps the 2 px outline and tab indicator).
- gui: tap targets stay ≥ 44 px (no size changes in this part).
- input: hover/press visuals only on `InputBegan/Ended`; touch gets the press state; no gameplay binding changes.
- localization: no new player text here; no literal strings.
- luau: `--!strict` kept; no literal colours, fonts or `TextSize = <n>` in `src/client` (`ui_scan` 0).

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/UiTheme.lua | Change | palette, fonts, radii, strokes, ClipInset formula |
| src/shared/UiStyle.lua | Change | LightTextFills, `hoverFill` |
| src/client/UiKit.lua | Change | hover/press fill, disabled text, flat header |
| src/client/{AdventPanel, EventShopPanel, LotManager, Music.client, QuestPanel, SavePicker.client, ShopPanel.client, TeamPanel.client, TeammateFinder.client}.lua, LotManagerTabs/{PricingTab, SupplierTab}.lua | Change | selected fills, close buttons |
| src/client/WorldLabels.client.lua | Change | billboard cards |
| tests/studio/Cases/UiStyle_Test.lua, UiTheme_Test.lua | Change | new token values |
| docs/PRODUCT_SPEC.md | Change (reviewer) | step 7 |

## Data and config (all PROVISIONAL look values)
`UiTheme.Colors` (RGB), replacing the current values; contrast checked (DarkText ≥ 8.5 on every fill, Muted ≥ 4.9, GoldText ≥ 4.7, Cream on Primary 4.77):

| Key | RGB | Role |
|---|---|---|
| Panel, Cream, Toast | 255,251,244 | cards, windows; light text on dark fills; text boxes |
| Row | 246,239,227 | list rows, secondary rail buttons |
| ListWell | 239,229,211 | list wells, bar tracks |
| Sand | 233,220,198 | secondary buttons |
| SandHover (new) | 224,209,184 | Sand hover/press |
| Selected (new) | 243,228,204 | selected tab/segment/mode fill |
| Gold | 183,121,47 | caramel accent: active icons, arrows, special outlines, bars (never a text fill) |
| GoldText | 138,90,36 | money and highlight text |
| Header | 132,85,34 | selected outline, tab indicator, Primary hover (distinct from GoldText so `textOn` lookups stay unique) |
| Primary | 156,100,40 | the one primary action per screen |
| Red | 168,85,63 | destructive only (delete, leave, remove) |
| Disabled | 226,219,207 | disabled fill (text Muted) |
| DarkText | 58,46,36 | espresso text and icons |
| Muted | 110,95,78 | secondary text (only on Panel/Row/ListWell) |
| Placeholder | 138,124,106 | |
| Outline | 216,199,170 | 1 px warm border, dividers |
| Shadow | 58,46,36 | |
| Valid | 111,143,106 | sage: valid ghost/highlight, open state |

- `Fonts = { Family = "rbxasset://fonts/families/BuilderSans.json", Weights = { Title = "Bold", Body = "SemiBold", Light = "Medium" } }`; `TextSize` unchanged.
- `CornerRadius = { Button = 10, Row = 10, Panel = 12 }`.
- `Style`: StrokeControl 1, StrokeSelected 2, StrokeCard 1, StrokeTitle 1.5, StrokeTransparency 0, GradientBottom 0.96, ShadowOffset 3, ShadowTransparency 0.82, DimTransparency 0.45, HeaderInset 2.
- `UiTheme.ClipInset = math.max(UiTheme.Style.StrokeSelected + UiTheme.Motion.hoverGrowMax + 2, 8)` (stays 8, so every clip-padded layout and test number is unchanged). Motion unchanged.

## Steps
1. UiTheme: apply the table and values above; add `Selected`, `SandHover`; comment "CM2-VIBE4a".
2. UiStyle: `LightTextFills = { Primary, Header, Red }` (Disabled removed). Add `function UiStyle.hoverFill(fill: string): string?` returning `"Header"` for `"Primary"`, `"SandHover"` for `"Sand"`, else nil.
3. UiKit fills:
   - Local `fillName(color: Color3): string?`: the first of `{"Primary","Sand","Selected","Red","Disabled","Panel","Row","Gold"}` whose `colors[name] == color`.
   - Weak table `hoverBase: { [GuiButton]: Color3 }`.
   - In `applyInteraction`, before the tween: for `hover`/`press`/`touchPress`, if `hoverBase[button] == nil` and `UiStyle.hoverFill(fillName(button.BackgroundColor3))` is a name H, store the base and set `BackgroundColor3 = colors[H]`. For `idle`, and for `release` when not hovering: if a base exists, clear it and restore it only while `BackgroundColor3` still equals that hover colour.
   - `setFill` and `setEnabled` clear `hoverBase[button]` first.
   - `setEnabled(button, false, fill)` sets fill Disabled and then `TextColor3 = colors.Muted`; enabling calls `setFill(button, fill)`.
4. UiKit `headerBand(title)`: `BackgroundTransparency = 1`, `TextColor3 = colors.DarkText`, `FontFace = UiTheme.fontFace("Title")`; keep the `HeaderInset` padding (now 2 px); add once a child Frame `HeaderRule` (AnchorPoint 0,1; Position `UDim2.new(0,0,1,0)`; Size `UDim2.new(1,0,0,1)`; `colors.Outline`; BorderSizePixel 0; Active false). `setSelected` code stays (values change through tokens).
5. Screens:
   - Every close button built with Red becomes Sand: Advent `CloseButton`, Event `CloseButton`, LotManager `CloseLotManager`, Music `CloseButton`, Quests `CloseButton`, Shop `Close`, TeamPanel `Close`, Finder `Close`.
   - Selected fills Gold → `Colors.Selected`: LotManager `updateTabs`, PricingTab `autoButton`, SupplierTab `modeBuy`/`modeSell`, ShopPanel category buttons, SavePicker size buttons, Finder size buttons, TeamPanel size buttons, QuestPanel daily day labels (`index == nextDay and claimable`).
   - Claim actions → Primary through `UiKit.setFill`: QuestPanel `setButton` (`setFill(button, if active then PRIMARY else SAND)`), Advent `renderDoors` claimable door (`PRIMARY`, add `local PRIMARY = UiKit.Colors.Primary`).
   - Every other Red (Leave, Remove, ConfirmDelete, SavePicker row buttons) stays.
   - Remove `GOLD`/`RED` locals that end up unused (selene).
6. WorldLabels `visit`: for a TextLabel with `LabelKind` under a BillboardGui, once (attribute `KitStyled`): BackgroundTransparency 0.04, `UiKit.card(label)` (Corner 10, 1 px Outline), and a UIPadding `Inset` with 6 px left and right. LotSign SurfaceGuis are untouched.
7. Docs, reviewer, same commit series: in PRODUCT_SPEC "UI look" replace the "Calm and creamy" and "Heavy type" bullets with one bullet: "**Cream/beige (owner 2026-11-28, CM2-VIBE4).** Cream cards and windows, espresso text, one caramel accent for the primary action, muted sage for success and muted brick only for destructive actions; no classic Roblox green, blue or red fills; Builder Sans Bold/SemiBold/Medium, no text outlines; 1 px warm borders, radius 10–12, soft shadow; our own line icons drawn in code (CM2-VIBE4b)." In "Vibe pass" item (5) replace "illustrated art … uploaded as images; it supersedes …" with "our own vector line icons drawn in code (no Figma, Firefly or other AI image service; no uploads), cream/beige palette (CM2-VIBE4)".

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiStyle_Test | button and tab decorations | radius 10, Thickness 1, Transparency 0 |
| UiStyle_Test | card and window decorations | card 10/1, window 12/1 |
| UiStyle_Test | header decorations | radius 10 |
| UiStyle_Test | text colour follows the fill | Cream on Primary, Header, Red; DarkText on Panel, Row, ListWell, Sand, Selected, Disabled, Cream |
| UiStyle_Test | motion and style tokens match 22a | Style values above (Motion unchanged) |
| UiStyle_Test | font roles | BuilderSans, Bold/SemiBold/Medium |
| UiStyle_Test | hover fill (new) | Primary→Header, Sand→SandHover, Panel→nil |
| UiTheme_Test | text colour pairs meet WCAG contrast | drop {DarkText,Gold} and {Cream,Disabled}; add {DarkText,Selected}, {DarkText,SandHover}, {DarkText,Disabled}, {GoldText,Selected}; fill loop adds Selected, SandHover; new `ratio("Gold","Panel") >= 3.0` |
| UiTheme_Test | clip inset covers every stroke and hover growth | unchanged (equals 8) |

## Playtest (Studio, via playtester)
Queued for CM2-RC5 (no Studio before RC5): smoke; open each rail window and the stocking bar, `probe ""` 0 problems each; hover `HudRailUI/Rail/ShopButton` (hook `interact hover`) → fill SandHover, `idle` → Sand.

## Acceptance
- `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` 856/856 (855 + hover fill), `lune run tests/tools/ui_scan.luau` 0, `rojo build`.
- `grep -n "colors.Red\|, RED)" src/client` shows only destructive buttons; no Gold fill under DarkText.
- No `UiTheme` layout function or phone baseline changed.

## Out of scope
Icons (4b), HUD card and rail hierarchy (4c), placement bar layout (4d), window icons and tabs (4e).

## Amendment 2026-11-28 (UI v2, owner-approved Figma)
Done as written (87a1adf, 3324223). The owner then approved the festive v2 look (Figma file tdqR6YjMoXikKkTFAGLCb7). CM2-VIBE4 now runs a → b → c → d → e → f → g: b assets and upload, c v2 tokens and skin kit (replaces this part's palette, fonts and radii; hover/press logic stays), d festive windows and icons, e HUD, f placement bars, g window contents. Step 7 (PRODUCT_SPEC "no uploads, icons in code") is superseded by CM2-VIBE4b step 8. The old b–e plans (code icons, v1 layout) are replaced; their logic decisions (IA, labels, Row/Gap/Return, read-only Open badge, Team and Find players kept separate) moved into e–g.
