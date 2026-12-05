# CM2-SEASON2-m — Winter decor models (4 cash decorations)

Implementer `modeler`; stop on gaps. **Art lane only** (files below); no `src/`, `.rbxm`, upload or **Studio**. Branch `wip/CM2-SEASON2`; never on `main` before the post-ad merge (Launch order item 3).

## Goal
Four original static models at `Decor/<id>` for the Winter decor shop (wired by -c), ready for the owner upload.

## Source of truth
`CM2-SEASON2.md` "Winter decor" (ids, names, envelopes); backlog entry (`docs/BACKLOG_LATER.md`); pattern `CM2-DECORECON-m.md` with Amendments 1-3 (on `origin/wip/CM2-DECORECON-b`); `CM2-DECO2c.md` (`star` helper); `CM2-DECO4a.md`/`4b.md` (notation, "rd"); quality-reference README; WF-ART3D evaluation (Blender kit only).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: **all four A** (sold in the shop, placed on the own lot, seen close up; every cash decor is A).

**Split (plan budget):** geometry in two sub-plans, two modeler runs in this order; this file binds both:
| Sub-plan | Models |
|---|---|
| `CM2-SEASON2-m1.md` | WinterSnowLantern, WinterIceSculpture |
| `CM2-SEASON2-m2.md` | WinterCountdownClock, WinterSnowCastle |

## Skill checks
- cm2-modeling: do not open `cm2_kit.py` (interface in the skill); flat shading, 6-10 sides, bevel 0.03-0.06 wood / 0.08-0.12 snow; no textures, text, logos; ≤ 3 render rounds per model.
- roblox-building: no gaps, floating parts or z-fighting (≤ 0.1 embedded is fine); 5-stud player scale; read back pivot, bounds, collider.
- roblox-lighting: no light objects, no particles; `LightWarm` (Neon) is the only glow, static, and only where the sub-plan puts it (lantern core, clock faces, castle windows); no `Bulb*` keys.
- Original only, provenance "original, cm2 kit, <date>"; no Toolbox, no generated, scanned or third-party mesh (WF-ART3D gate); no palette or kit change.
- A value that leaves a gap or leaves the envelope is fixed in the render loop and listed as a deviation (as DECO4a/4b, DECORECON-m Amendment 3); anything else stops the run.

## Contract (all four)
Origin = footprint centre on the ground; front -Y; whole model inside the envelope: Blender x ±X/2, y ±Z/2, z 0..H. One collider `Body` (`K.collider`), no attachments, `requiredAttachments` []. `sys.path[:0] = ["tools/art/kit"]`; `K.seed(n)` first in `build()`; end with `K.run(build, tier="A")`. Static: nothing animated, no scripts. At most 10 palette keys per model (= MeshParts).
**Binding rules from DECORECON-m:** every `K.ball` names `detail` (2 = 80 tris, 1 = 20 tris; Amendment 2); no `K.wheel` (none needed; Amendment 1's local `wheel` helper if a wheel is ever added); over budget → drop hidden-face bevels first (faces under roofs, against walls or the ground), then the sub-plan's named reductions; `star(...)` = the DECO2c helper copied from `MarketChristmasPyramid/build.py`.
**Notation:** DECO4a (`Part__Key`; box size@loc; cyl r,d (8 sides unless nN); cone r1→r2,d; ball r, d1/d2 = detail; r(x,y,z) degrees, Euler XYZ; b bevel; ± mirrored pair) plus "rd(v)" (DECO4b). A tilt that looks reversed in the render: flip that sign (deviation).

## asset.json (schema 1, version 1, `upload` {}, `requiredAttachments` [])
| artPath | displayName | tier | maxTriangles | maxMeshParts | X x Z x H | `K.seed` | Expect |
|---|---|---|---|---|---|---|---|
| Decor/WinterSnowLantern | Snow Lantern | A | 1600 | 10 | 4 x 4 x 4 | 106 | ~1290 / 5 MP |
| Decor/WinterIceSculpture | Ice Swan Sculpture | A | 1600 | 10 | 4 x 4 x 7 | 107 | ~1150 / 6 MP |
| Decor/WinterCountdownClock | New Year Clock | A | 2400 | 10 | 4 x 4 x 12 | 108 | ~1580 / 9 MP |
| Decor/WinterSnowCastle | Snow Castle | A | 3200 | 10 | 8 x 8 x 10 | 109 | ~2600 / 9 MP |
Budgets vs the same price step (built/budget): GiftPile 904/1800, SantaMailbox 656/1400, CarouselHorse 1464/2000, ChristmasPyramid 2320/3200. Seeds 106-109 are free on `origin/main` and all `origin/wip/*`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `assets/art/source/Decor/<id>/{build.py,model.blend,asset.json}` (4) | New | sources |
| `assets/art/previews/Decor/<id>.png`, `<id>_front.png` (4 + 4) | New | copies of `_build/.../preview_34.png` and `preview_front.png` |
| `docs/MODEL_INTEGRATION.md` | Change | section "Decor art (CM2-SEASON2-m)" after the last "Goods art (CM2-SEASON2-…)" section, extended by m2 |
| `docs/PROGRESS.md` | Change | evidence per sub-plan |

## Steps (per model, both sub-plans)
1. Write `build.py` (geometry from the sub-plan; docstring as `FrostIceLantern/build.py`, "Values: docs/plans/CM2-SEASON2-m<n>.md") and `asset.json` (table above).
2. `blender -b --factory-startup --python assets/art/source/Decor/<id>/build.py -- --out assets/art/source/Decor/<id>/model.blend` → `CM2_KIT_OK triangles=… meshparts=…`.
3. `lune run tools/art/art.luau export Decor/<id>` (pivot, bounds inside the envelope, `Collider_Body`), then `lune run tools/art/art.luau render Decor/<id>` (Blender; no Studio). Check `preview_34.png` (`preview_front.png` for the front) against README checklist 1-7; once per sub-plan compare with `previews/Decor/MarketChristmasPyramid.png` (same level).
4. Over budget → Contract order. Fix gaps from the render; list them as deviations.
5. Copy the two previews to `assets/art/previews/Decor/`. **Never** run `art.luau build`, `upload` or `normalize` (owner batch, PC entry below).
6. After the sub-plan's two models: `rojo build release.project.json -o release.rbxlx`, `lune run tools/art/art.luau verify release.rbxlx` (0 failed; the new models count as pending until the upload), `lune run tools/check.luau`.
7. MODEL_INTEGRATION in the DECO4c format (paths, tier, envelopes, tris, MP, budgets, seeds, collider and bounds read back, Neon parts, "asset id: pending PC upload", deviations, provenance); PROGRESS: tris/MP, rounds, fixes. Stage own files by path.

## Tests (headless)
None new; `lune run tools/check.luau` PASS, count unchanged.

## Playtest (Studio, via playtester)
None (no `.rbxm` before the upload); the look check on a lot runs in -c step 107 WINTER_SHOP; the reviewer adds one "Studio-Test ausstehend" line per sub-plan.

## Acceptance
- Per model: `CM2_KIT_OK` within budget; export contract green (bounds in the envelope, `Collider_Body`, one Neon group exactly where the sub-plan puts `LightWarm`, none on the sculpture); checklist 1-7 PASS with renders; `_front.png` reads as the named object.
- Per sub-plan: `art.luau verify` 0 failed (pending = not yet uploaded, BLOCKED by the PC entry); check PASS.

## Owner upload (PC entry draft; the planner files it in `docs/CLAUDE_BACKLOG.md` when m2 is reviewed; next free number at filing, now PC-53)
### PC-53 Vier Winter-Deko-Modelle hochladen (CM2-SEASON2-m)
- Status: offen (erst nach dem RC10-Publish; Upload bis Do 2026-12-17) · Art: zugriff
- Problem: Die 4 Winter-Dekos (Schneelaterne, Eisschwan, Neujahrsuhr, Schneeburg) liegen als Quelle auf `wip/CM2-SEASON2` (`<SHA m1>`, `<SHA m2>`); den Upload führen die Agenten nicht aus (DECISION_LOG 2026-12-03, wie PC-51/52). Ohne Upload bleibt der Winter-Deko-Shop ab 2026-12-26 aus.
- Deine Schritte: 1. PowerShell öffnen (gern direkt nach PC-52). 2. Ausführen:
  `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\season2 wip/CM2-SEASON2; cd .claude\worktrees\season2; foreach ($d in "SnowLantern","IceSculpture","CountdownClock","SnowCastle") { lune run tools/art/art.luau build "Decor/Winter$d" }`
  Zweig schon anderswo ausgecheckt (z. B. von PC-51): dorthin `cd`, `git pull`, nur die `foreach`-Schleife. 3. Im Chat: „PC-53 hochgeladen“ (bei Fehler die letzte Meldung dazu).
- Prüfen: 4 Dateien `assets/art/rbxm/Decor/Winter*.rbxm`; jede der 4 `asset.json` hat `upload.modelAssetId` und `"version": 2`.
- Blockiert: CM2-SEASON2-c (`WinterEnabled`, Studio-Schritt 107)
- Danach: CM2-SEASON2-m: Reviewer führt `art.luau verify` aus (0 pending, 0 failed), committet `.rbxm` und `upload`-Blöcke auf dem Zweig, Asset-IDs in MODEL_INTEGRATION, push.
- WIP-Branch: wip/CM2-SEASON2 · Seit: <Datum>, planner

## Out of scope
`src/` (-c), shop pictures (PC-47), animation, sound, particles, light objects, uploads, Studio.
