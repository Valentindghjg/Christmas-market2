# CM2-SEASON2-b1b — Winter goods, HQ 2 (Knitted Mittens, Snow Boots, Ice Skates, Snowshoes)

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-SEASON2-b1.md`** (tier A, skill checks, contract, `band`/`bow`, asset.json, steps 1-7, acceptance, no upload, no Studio). Runs after b1a (uses its ArtPalette keys).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A**.

## Geometry
"z a..b" = bottom..top. Every model ends with `K.attachment("TreeBase",(0,0,0))`, its collider, then `band`/`bow` unless `CM2_NO_WRAP`.

### 5. KnitMittens (seed 94; peg board, three mitten pairs on cords)
Keys (8): WoodWarmShade, WoodWarm, RoofRed, WoolBlue, RoofGreen, FabricCream, SnowWhite, WrapRibbon.
- `Base__WoodWarmShade` box (3.4,2.0,0.3)@(0,0,0.15) b0.04; uprights box (0.3,0.3,4.6)@(±1.5,0.4,2.6) b0.03; header box (3.6,0.4,0.3)@(0,0.4,4.85) b0.03; pegs cyl r0.06 d0.3 n6 r(90,0,0)@(px,0.17,pz).
- `Board__WoodWarm` box (3.0,0.16,3.4)@(0,0.4,3.0) b0.03 (z 1.3..4.7).
- Snow: `K.snow_cap((3.4,0.36,0.1),(0,0.4,5.0))`; `K.snow_cap((3.2,1.0,0.1),(0,−0.45,0.3))`.
- Pairs (px, pz, main key): (−0.8, 4.2, `Mitt__RoofRed`), (0.8, 4.2, `MittB__WoolBlue`), (0, 2.6, `MittC__RoofGreen`). Mittens at x = px ∓ 0.32 (A left, B right), zc = pz − 0.75:
  - palm box (0.55,0.26,0.75)@(x,0.1,zc) b0.12 (main key);
  - thumb box (0.2,0.22,0.36)@(x ∓ 0.33,0.1,zc−0.05), A r(0,25,0), B r(0,−25,0), no bevel (main key; tip points down and outward);
  - `Cuff__FabricCream` cuff box (0.6,0.3,0.25)@(x,0.1,zc+0.48) b0.06 and knit band box (0.57,0.28,0.08)@(x,0.1,zc+0.05);
  - cord `Cuff__FabricCream` box (0.7,0.05,0.12)@(px,0.12,pz−0.09) (touches both cuffs and the peg).
- `K.collider("Body",(3.4,2.0,5.1),(0,0,2.55))`. Wrap: `band(0,0.4,3.3,0.3,0.9)`, `bow(0,0.19,0.9)`.
- Expect 8 MP, 1150-1300 tris. Reductions: knit bands off, uprights bevel off.

### 6. SnowBoots (seed 95; two-shelf shoe rack, two pairs of fur-cuffed boots)
Keys (8): WoodWarmShade, WoodWarm, MetalDark, BarkBrown, WoolBlue, FabricCream, SnowWhite, WrapRibbon.
- `Rack__WoodWarmShade` plinth box (3.5,2.2,0.2)@(0,0,0.1) b0.04; sides box (0.2,2.0,3.8)@(±1.6,0,2.1) b0.03 (z 0.2..4.0).
- `Shelf__WoodWarm` top board box (3.5,2.1,0.16)@(0,0,4.08) b0.03; shelf box (3.0,1.9,0.16)@(0,0,2.1) (z 2.02..2.18).
- `K.snow_cap((3.3,1.9,0.12),(0,0,4.16))`.
- Boot at (x, s) (toe −Y): `Sole__MetalDark` box (0.6,1.2,0.14)@(x,−0.1,s+0.07) b0.03; foot box (0.56,1.1,0.5)@(x,−0.12,s+0.39) b0.1; shaft cyl r0.3 d0.95 n8 @(x,0.22,s+0.955); `Fur__FabricCream` cuff cyl r0.36 d0.22 n8 @(x,0.22,s+1.43). Lower pair `Boot__BarkBrown` x ±0.45, s 0.2; upper pair `BootB__WoolBlue` x ±0.45, s 2.18; the right boot of each pair at y + 0.08 (y offsets add to every part of that boot).
- `K.collider("Body",(3.5,2.2,4.2),(0,0,2.1))`. Wrap: `band(0,0,3.4,2.0,2.9)`, `bow(0,−1.06,2.9)`.
- Expect 8 MP, 900-1100 tris. Reductions: sole bevels off.

### 7. IceSkates (seed 96; post with a crossbar, two skate pairs hanging by their laces)
Keys (8): WoodWarmShade, WoodWarm, FabricCream, MetalDark, StoneGray, RoofRed, SnowWhite, WrapRibbon.
- `Base__WoodWarmShade` cyl r1.1 d0.3 n8 @(0,0,0.15) b0.04; `Snow__SnowWhite` cyl r0.95 d0.08 n8 @(0,0,0.34).
- `Post__WoodWarm` box (0.3,0.3,4.6)@(0,0,2.6) b0.03; bar box (3.0,0.24,0.24)@(0,0,4.6) b0.03; finial ball r0.2 detail=2 @(0,0,5.08); `K.snow_cap((2.9,0.24,0.06),(0,0,4.72))`.
- Skate at (x, t) (t = shaft top, toe −Y): shaft box (0.4,0.6,0.75)@(x,0.15,t−0.375) b0.08; foot box (0.4,1.1,0.4)@(x,−0.1,t−0.95) b0.1; `Blade__StoneGray` posts box (0.1,0.12,0.25)@(x,y,t−1.27) for y −0.45, 0.25, blade box (0.06,1.3,0.14)@(x,−0.1,t−1.45), toe curl box (0.06,0.24,0.14)@(x,−0.85,t−1.38) r(−35,0,0); `Laces__RoofRed` front strip box (0.14,0.04,0.6)@(x,−0.16,t−0.4) and hanging lace box (0.04,0.04,4.48−t)@(x,0.1,(t+4.48)/2).
- Pair 1 `Skate__FabricCream` x −1.3, −0.8, t 3.9; pair 2 `SkateB__MetalDark` x 0.8, 1.3, t 3.7.
- `K.collider("Body",(3.0,2.2,5.2),(0,0,2.6))`. Wrap: `band(0,0,0.3,0.3,1.4)`, `bow(0,−0.21,1.4)`.
- Expect 8 MP, 1000-1200 tris. Reductions: blade posts 2 → 1 (y −0.1), shaft bevel off.

### 8. Snowshoes (seed 97; two crossed wooden snowshoes leaning on a post)
Keys (6): WoodWarmShade, WoodWarm, FabricCream, BarkBrown, SnowWhite, WrapRibbon.
- `Base__WoodWarmShade` box (2.4,1.6,0.3)@(0,0,0.15) b0.04; `K.snow_cap((2.2,1.4,0.1),(0,0,0.3))`; post box (0.3,0.3,4.4)@(0,0.5,2.5) b0.03; cap box (0.45,0.45,0.15)@(0,0.5,4.78); `K.snow_cap((0.45,0.45,0.08),(0,0.5,4.855))`.
- Local helper `shoe(y, tau)`: centre c = (0, y, 2.0), a = 0.65, b = 1.7; R(u, w) = (u·cosτ + w·sinτ, −u·sinτ + w·cosτ) in (x, z) about c.
  - `Frame__WoodWarm`: P_i = R(a·cos θ_i, b·sin θ_i), θ_i = 30°·i (i 0..11, P_12 = P_0); segment i box (0.12, 0.1, |P_{i+1}−P_i| + 0.06) at the midpoint, r(0, atan2(dx, dz) in degrees, 0).
  - `Lacing__FabricCream`: cross straps box (2a·√(1−(w/b)²), 0.06, 0.1) at R(0, w), r(0, τ, 0), w −1.0, −0.4, 0.4, 1.0; centre strap box (0.1, 0.06, 3.2) at c, r(0, τ, 0).
  - `Binding__BarkBrown` box (0.5,0.14,0.4) at R(0, 0.2), y − 0.07, r(0, τ, 0), b0.04.
- Shoes: `shoe(0.28, 20°)` and `shoe(0.17, −20°)` (bottoms 0.33 into the snow, tops 3.67).
- `K.collider("Body",(2.4,1.6,4.9),(0,0,2.45))`. Wrap: `band(0,0.5,0.3,0.3,4.2)`, `bow(0,0.29,4.2)`.
- Expect 6 MP, 800-950 tris. Below 600: frame 12 → 16 segments (θ_i = 22.5°·i), then stop and report.

## Acceptance
As the parent, plus: `_front.png` reads as mittens on a board, boots on a rack, hanging skates, crossed snowshoes.

## Owner upload (PC draft for all of b1; filed after b1b review and SEASON2-a A1; next free number at filing, now PC-51)
### PC-51 Acht Winter-Waren-Modelle hochladen (CM2-SEASON2-b1)
- Status: offen · Art: zugriff
- Problem: Die 8 Waren (Brennholz bis Schneeschuhe) liegen als Quelle auf `wip/CM2-SEASON2` (`<SHA>`); Uploads machst du (DECISION_LOG 2026-12-03). Ohne sie bleibt der Markt im Winter bei Bäumen (S2). Bis Do 2026-12-17.
- Deine Schritte: 1. PowerShell öffnen. 2. Ausführen:
  `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\season2 wip/CM2-SEASON2; cd .claude\worktrees\season2; foreach ($g in "FirewoodBundle","WoolScarf","SnowShovel","WoodenSled","KnitMittens","SnowBoots","IceSkates","Snowshoes") { lune run tools/art/art.luau build "Goods/$g" }`
  Zweig schon anderswo ausgecheckt: dorthin `cd`, nur die `foreach`-Schleife. 3. Im Chat: „PC-51 hochgeladen“ (bei Fehler die letzte Meldung dazu).
- Prüfen: 8 Dateien `assets/art/rbxm/Goods/*.rbxm`; jede `asset.json` hat `upload.modelAssetId` und `"version": 2`.
- Blockiert: CM2-SEASON2-c (`WinterEnabled`).
- Danach: Reviewer committet `.rbxm` und `upload`-Blöcke auf dem Zweig (verify 0 pending, 0 failed), Asset-IDs in MODEL_INTEGRATION, push.
- WIP-Branch: wip/CM2-SEASON2 · Seit: <Datum>, planner
