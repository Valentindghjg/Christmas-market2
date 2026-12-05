# CM2-PLACEGHOST — Tree-shaped placement ghost

Written by: `planner`. Rule: everything below is decided; if something is missing, the implementer stops and reports.

## Goal
While stocking a bay, every tree ghost is a translucent clone of the tree being placed (species and size), tinted green on a valid and red on an invalid spot, over today's footprint ring, instead of the green cylinder.

## Source of truth
Backlog CM2-PLACEGHOST (owner 2026-12-05 ~01:45); `docs/plans/CM2-DECORPLACE.md` "CM2-PLACEGHOST split" and Amendment 1 (on `wip/CM2-DECORPLACE`); `WorldService.buildTree` (Display role: art at native size, pivot = foot, yaw = `transform.rotation`); tree art ≤ 7 MeshParts coloured by `part.Color` (`tools/art/lib/Normalize.luau`).

## Implementer tier
Tier: M. Reason: client-only pooled ghost logic over 3 modules; no save, money or remote change.

Branch `wip/CM2-PLACEGHOST` from `wip/CM2-DECORPLACE` (or `main` once merged). Not green by the freeze (Sun 12:00 CET) = after the ad.

## Skill checks
- Pool: one lazy clone per (size, slot), reused; hidden = parented to nil. `pose`/`tint` skip when unchanged (render runs every frame).
- Clones stripped of scripts, sounds, particles, lights, prompts, GUIs; no collision, query, touch or shadow.
- Part cap `GHOST_MAX_PARTS` → cylinder fallback (phone budget). Destroy all pooled clones on exit.
- `--!strict`, typed exports; no new player text; Rojo is the source of truth.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/TreeArt.lua` | Change | Pure ghost data: constants, template choice, scale, tint name. |
| `src/client/PlaceGhost.lua` | Change | +6 functions, type `Ghost`; 5 existing signatures byte-identical. |
| `src/client/StockingMode.client.lua` | Change | Ghost pool, show/hide per slot, exit cleanup, action `stockghost`. |
| `tests/studio/Cases/TreeArt_Test.lua` | Change | +3 tests. |
| `tests/headless/run.luau` | Change | +1 client needle test. |
| `docs/TEST_PLAN.md` | Change | One bullet in §3b for the `stockghost` hook. |

## Data and config
In `TreeArt` (no GameConfig change): `TreeArt.GHOST_MAX_PARTS = 16` (PROVISIONAL), `TreeArt.GHOST_TINT = 0.6` (lerp toward the tint, PROVISIONAL). Transparency: `modelGhost` default 0.5. Colours: today's `VALID_COLOR` / `INVALID_COLOR`. No save, schema, remote or Localization change.

## Steps
1. **TreeArt** (pure, after `choose`):
   - `TreeArt.ghostColorName(valid: boolean): string` → `"Valid"` or `"Red"`.
   - `TreeArt.ghostScale(sizeId: any, artHeight: number): number` → `TreeArt.artScale("Display", sizeId, artHeight)`.
   - `TreeArt.ghostTemplate(root: any, find: (any, string) -> (any, string?), speciesId: any, sizeId: any, partCount: (any) -> number): any?` → `choice = TreeArt.choose(root, find, "Display", speciesId, sizeId)`; nil when `choice.template == nil`; `n = partCount(choice.template)`; nil when `n < 1 or n > GHOST_MAX_PARTS`; else the template.
2. **PlaceGhost** (add after `modelGhost`; require nothing new):
   - `export type Ghost = { model: Model, parts: { BasePart }, base: { Color3 }, tint: string, pivot: CFrame? }`
   - `PlaceGhost.stripEffects(model: Model)` — `Destroy` descendants that `IsA` `LuaSourceContainer`, `Sound`, `ParticleEmitter`, `Fire`, `Smoke`, `Sparkles`, `Light`, `Beam`, `Trail`, `ProximityPrompt`, `ClickDetector`, `LayerCollector`, `Highlight` (collect first).
   - `PlaceGhost.partCount(model: Model): number` — BasePart descendants.
   - `PlaceGhost.record(model: Model): Ghost` — `parts` = BasePart descendants with `Transparency < 1`, `base` = their `Color`, `tint = ""`, `pivot = nil`.
   - `PlaceGhost.tint(ghost: Ghost, name: string, color: Color3, amount: number)` — return when `ghost.tint == name`; else each `parts[i].Color = base[i]:Lerp(color, amount)`; `ghost.tint = name`.
   - `PlaceGhost.pose(ghost: Ghost, foot: Vector3, yawDegrees: number)` — `cf = CFrame.new(foot) * CFrame.Angles(0, math.rad(yawDegrees), 0)`; return when `ghost.pivot == cf`; `model:PivotTo(cf)`; `ghost.pivot = cf`.
   - `PlaceGhost.show(ghost: Ghost, parent: Instance?)` — sets `model.Parent = parent` only when different (nil hides).
3. **StockingMode:** require `ArtLibrary`, `TreeArt`. Session fields: `templates: { [string]: any }` (sizeId → template or `false`), `treePool: { [string]: { [number]: PlaceGhost.Ghost } }`, `holdMouse: Vector2?`; initialise `{}`, `{}`, `nil` in `start`. `newGhost`, `ghostPart`, `TREE_HEIGHT`, `SIZE_SCALES` stay (ring + fallback).
4. **`local function treeGhost(current: Session, index: number): PlaceGhost.Ghost?`** — template `current.templates[sizeId]`; when nil: `TreeArt.ghostTemplate(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find, current.speciesId, current.sizeId, PlaceGhost.partCount) or false`; `false` → nil. Pool `treePool[sizeId]` (create `{}`); missing entry: `model = PlaceGhost.modelGhost(template, current.ghostFolder, "StockTreeGhost_" .. index)`, `PlaceGhost.stripEffects(model)`, `ScaleTo(TreeArt.ghostScale(sizeId, bounding-box height))` only when ~= 1, store `PlaceGhost.record(model)`.
5. **Replace `showGhost`/`hideGhost`** by `showSlot(current, index, position: Vector3, valid: boolean)` and `hideSlot(current, index)`:
   - showSlot: Footprint as today (colour, 0.5). Other sizes' `treePool[s][index]` → `show(g, nil)`. `art = treeGhost(current, index)`; art → Body `Transparency = 1`, `PlaceGhost.show(art, current.ghostFolder)`, `PlaceGhost.pose(art, position, current.rotation)`, `PlaceGhost.tint(art, TreeArt.ghostColorName(valid), color, TreeArt.GHOST_TINT)`; nil → today's Body cylinder code.
   - hideSlot: Footprint and Body `Transparency = 1`; `show(g, nil)` for every size's `treePool[s][index]`.
   - `render`'s three hide loops and the row loop call these by index (same branches).
6. **`exit`:** before `current.ghostFolder:Destroy()`, `Destroy` every `treePool` model. `maybeAutoClose` and its call sites stay unchanged (PLACEBAR-CLOSE).
7. **RenderStepped desktop branch:** `local mouse = UserInputService:GetMouseLocation()`; `if current.holdMouse == nil or PlacePointer.mouseMoved(current.holdMouse, mouse) then current.holdMouse = nil` and aim as today; else keep the pointer. Only the hook sets it.
8. **Studio action** at module end, before `PromptTriggered`: `UiKit.setStudioAction("stockghost", function(arg: string) ... end)`. Args: `"open <bayIndex>"` (the own plot's `ProximityPrompt` with `PromptKind == "StockBay"`, `BayIndex == n` → `start(prompt)`; none → `NoBay`); `"state"`; `"spot <x> <z>"` (`current.pointer = {x, z}`, `holdMouse = GetMouseLocation()`, `render`); `"size <Small|Medium|Large>"` → `chooseSize`; `"row"` → `toggleRow`; `"turn"` → `rotate`; `"close"` → `exit()`. State: `{ok = true, open, speciesId, sizeId, rowOn, rotation, x, z, placeCount, pooled, ghosts}`; `pooled` = all pool entries; `ghosts` = per slot with Footprint `Transparency < 1`: `{index, kind = "art"|"cylinder", path = TreeArt.path(...), tint ("" for cylinder), parts, canQuery (any art part), px, pz}` (art pivot else Footprint, 0.01). Closed: `{ok = true, open = false, leftovers}` = workspace descendants named `StockTreeGhost_*`. Errors `{ok = false, errorCode}`: `BadArgument`; `NotOpen` (no session).
9. Header comments of both modules name CM2-PLACEGHOST; `docs/TEST_PLAN.md` §3b: one bullet for the `stockghost` hook and its args.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `TreeArt_Test.lua` | ghost tint name | `ghostColorName(true) == "Valid"`, `(false) == "Red"`; `0 < GHOST_TINT < 1` |
| same | ghost scale per size | `ghostScale(s, h) == 1` for every size, h 5 and 9, and `("Medium", 0)` |
| same | ghost template and fallback | fake root (existing `node` helper) with `Trees/BlueSpruce/Small` Model: partCount stub 7 → that node; 0 → nil; 17 → nil; 16 → node; `"Large"` (missing) → nil; root nil → nil |
| `tests/headless/run.luau` | client > tree-shaped placement ghost (CM2-PLACEGHOST) | StockingMode has `TreeArt.ghostTemplate(`, `PlaceGhost.modelGhost(`, `PlaceGhost.stripEffects(`, `PlaceGhost.tint(`, `PlaceGhost.pose(`, `setStudioAction("stockghost"`, `maybeAutoClose(current) -- CM2-PLACEBAR-CLOSE`; lacks `local function showGhost`; PlaceGhost.lua still contains the 5 `function PlaceGhost.…` signature lines verbatim, copied from the DECORPLACE file |

## Playtest (Studio, via playtester)
Desktop 1564x730; clicks and moves via `user_mouse_input`; keys do not reach the game: use `StudioUiHook:Invoke("stockghost", ...)`. Setup: a bay with all three sizes of one species (bay setup of `Steps/Core.lua` or a supplier buy), `open <bay>`; a screenshot per step.
1. `state` → `ghosts[1]`: kind `art`, `parts` 1-16, `canQuery` false, tint `Valid`; a translucent green tree on the ring.
2. Mouse over 3 lot points → `x`/`z` change, the tree follows.
3. `size Large`, `size Small` → path changes, size visibly changes, one tree shown, `pooled` +1 per new size.
4. `row` → `#ghosts == min(stock, 10)`, all `art`; aim the row into the stand or lot edge → last ghost `Red`.
5. `turn` → `rotation` 45, ghost yaw turned.
6. Note `px/pz`, real click on a green single spot → new `DisplayedTree_*` pivot within 0.05 studs (X, Z), `LotX/LotZ` = `x/z`. Then `spot <LotX> <LotZ>` → `Red` tree.
7. Place until the bay is empty → bar auto-closes after ~0.8 s (PLACEBAR-CLOSE); `state` → `open` false, `leftovers` 0.
8. Decor: `decorGate`/`decorCrate` (MarketSnowyBench), crate Place → `decorplace state` `ghostModel` true; bench in its own colours.
9. Runner `{ only = {...} }`: smoke plus the G14 and PLACEBAR steps and 51, 91, 100 → PASS.
10. Phone emulator 844x390, Row of 10: no visible stutter; frame time goes to the RC10 phone check (8).

## Acceptance
- Checks: `lune run tools/check.luau` green; tests = DECORPLACE branch count + 4 (1563/1563 on d974984).
- Backlog (a)-(e): playtest 1-10 PASS; no `src/server` or `Localization.lua` in the diff; PlaceGhost signatures unchanged.

## Out of scope
- Decor ghost look (DECORPLACE's); tree LOD meshes; `Stocking` maths, the bar, server checks; the Store target Highlight.
