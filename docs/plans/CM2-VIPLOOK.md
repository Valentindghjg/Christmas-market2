# CM2-VIPLOOK — Rich VIP guest look

Written by `planner` (Opus 5.5); pipeline `cm2-task`. Anything missing: stop and report.

## Goal
`NpcLook.vip()` returns one fixed "rich guest" look (long dark coat with fur collar, top hat with gold band, gold scarf and gloves, sunglasses) that `NpcAvatar.build` renders with own Parts.

## Source of truth
Backlog CM2-VIPLOOK; DECISION_LOG "a bus with passengers, VIP guest ..." (2026-12-03); `docs/plans/CM2-VIP.md` step 6. Look choices PROVISIONAL.

## Implementer tier
Tier: S. Reason: the look is code-built from Parts in `src/` and follows the existing `NpcLook`/`NpcAvatar` pattern, so **code lane** (`implementer`), not the art lane: no Blender, upload or manifest; no save, money or remote change. Art bar: quality tier A.

## Skill checks
- Every new Part goes through `cloth()`: unanchored, `Massless`, `CanCollide/CanQuery/CanTouch = false`, welded, CollisionGroup `CustomerNpc` (set by the existing loop).
- Offsets from head/torso CFrames, sizes relative to body parts; no world coordinates.
- Material and colour explicit; colours only from `Customers.Npc.VipLook`.
- Budget: at most 8 own Parts for the VIP (customers 4, staff 5); no scripts or asset loads.
- `--!strict`; new `Look` fields optional so `forVisit` and `forStaff` stay valid.
- Animations, WalkSpeed, `ScaleTo` path unchanged.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `Customers.Npc.VipLook` palette |
| `src/shared/NpcLook.lua` | Change | optional Look fields, `NpcLook.vip()` |
| `src/server/Services/NpcAvatar.lua` | Change | render top hat, sunglasses, fur collar, coat skirt |
| `tests/studio/Cases/NpcLook_Test.lua` | Change | 2 tests (headless) |

## Data and config
Insert after `Look = {...},` in `GameConfig.Customers.Npc` (all PROVISIONAL):
```lua
VipLook = { -- CM2-VIPLOOK: the rich VIP guest, own palette (RGB)
	Skin = { 234, 184, 146 },
	Coat = { 30, 28, 38 }, -- near-black
	Pants = { 36, 36, 44 },
	Scarf = { 226, 186, 60 }, -- gold scarf, also gloves
	Hat = { 18, 18, 22 },
	HatBand = { 226, 186, 60 },
	Fur = { 242, 236, 224 }, -- cream fur collar
	Boots = { 22, 18, 16 },
	Glasses = { 12, 12, 14 },
	Scale = 1.04,
},
```

## Steps
1. `NpcLook.lua`: add to `export type Look` the optional fields `topHat: boolean?`, `hatBand: Rgb?`, `furCollar: Rgb?`, `longCoat: boolean?`, `sunglasses: Rgb?`. Add after `forStaff`:
   `function NpcLook.vip(): Look` returning, from `GameConfig.Customers.Npc.VipLook` (`v`): `skin = v.Skin, coat = v.Coat, pants = v.Pants, scarf = v.Scarf, beanie = v.Hat, boots = v.Boots, pompom = false, scale = v.Scale, topHat = true, hatBand = v.HatBand, furCollar = v.Fur, longCoat = true, sunglasses = v.Glasses`.
2. `NpcAvatar.lua`, `cloth(...)`: add a last optional parameter `material: Enum.Material?` (default `Enum.Material.Fabric`); existing calls unchanged.
3. `NpcAvatar.build`: let `d = headSize.X`, `UP = CFrame.Angles(0, 0, math.rad(90))` (Cylinder axis X stands up), `top = headSize.Y * 0.5`.
   - If `look.topHat`: skip Beanie and Pompom; build (colour `look.beanie` unless stated):
     | Name | Shape | Size | CFrame | Material |
     |---|---|---|---|---|
     | HatBrim | Cylinder | (0.12, d*1.55, d*1.55) | `head.CFrame * CFrame.new(0, top, 0) * UP` | SmoothPlastic |
     | HatCrown | Cylinder | (headSize.Y*0.95, d*1.0, d*1.0) | `head.CFrame * CFrame.new(0, top + 0.06 + headSize.Y*0.475, 0) * UP` | Fabric |
     | HatBand | Cylinder | (0.16, d*1.04, d*1.04), colour `look.hatBand` (fallback `look.scarf`) | `head.CFrame * CFrame.new(0, top + 0.06 + 0.1, 0) * UP` | SmoothPlastic |
   - Else: Beanie and Pompom exactly as now.
   - Scarf and ScarfTail: unchanged (gold for the VIP).
   - If `look.sunglasses`: `Sunglasses`, Block, (d*0.8, headSize.Y*0.16, 0.08), `head.CFrame * CFrame.new(0, headSize.Y*0.08, -headSize.Z*0.5 - 0.03)`, colour `look.sunglasses`, SmoothPlastic.
   - If `look.furCollar`: `FurCollar`, Block, (torsoSize.X*0.95, 0.4, torsoSize.Z*1.3), `torso.CFrame * CFrame.new(0, torsoSize.Y*0.5, 0)`, colour `look.furCollar`, Fabric.
   - If `look.longCoat`: find `LowerTorso` (BasePart, else skip): `CoatSkirt`, Block, (lt.Size.X*1.12, 1.1, lt.Size.Z*1.2), `lt.CFrame * CFrame.new(0, -lt.Size.Y*0.5 - 0.5, 0)`, colour `look.coat`, Fabric.
   - Apron unchanged. VIP total: 3 hat + 2 scarf + Sunglasses + FurCollar + CoatSkirt = 8.
4. `CustomerNpcWorld` unchanged (CM2-VIP wires it).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| NpcLook_Test | "vip look is fixed and from the VIP palette" | two `vip()` calls equal field by field; `coat/pants/scarf/skin/boots/beanie(=Hat)/hatBand/furCollar/sunglasses/scale` equal `VipLook` entries; `topHat == true`, `longCoat == true`, `pompom == false`, `apron == nil` |
| NpcLook_Test | "vip differs from every visit look" | for n = 1..50: `forVisit(n).topHat == nil`, `forVisit(n).sunglasses == nil`, coat key of `vip()` ~= coat key of `forVisit(n)`; `forStaff("Cashier").topHat == nil` |

## Playtest (Studio, via playtester)
Queue in "Studio-Test ausstehend" (no save, money or world wiring); may run with CM2-VIP step "102".
1. Server command bar: `NpcAvatar.build(NpcLook.vip())` into Workspace 10 studs before the spawn, `startAnimations`, `moveTo` 20 studs.
2. Read back: parts `HatBrim, HatCrown, HatBand, Sunglasses, FurCollar, CoatSkirt, Scarf, ScarfTail` exist, no `Beanie`; every BasePart `CanCollide == false`, `CollisionGroup == "CustomerNpc"`; own parts `Massless`; it walks to the target, no fling.
3. Front screenshot (or BLOCKED as for world shots). `forVisit(1)` build still has Beanie.

## Acceptance
- `lune run tools/check.luau` PASS; tests = count before the task + 2 (1492/1492 at the last entry → 1494/1494 if nothing landed between).
- Backlog (a)-(d): Parts look; at most 8 own Parts, no collisions, animations unchanged; headless tests; Studio readback plus screenshot or BLOCKED.

## Out of scope
Visit wiring, `VipGuest`, prompt, sports car (CM2-VIP); MeshParts or uploads; cuffs, cane, other extras.
