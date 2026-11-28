# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archived 2026-11-25 (entries CM2-UVF13 step 1, CM2-UVF12, CM2-UVF11, CM2-SLIM4, CM2-SLIM2, CM2-SLIM3): [archive/PROGRESS_2026-11-25_to_2026-11-25_CM2-UVF13-SLIM.md](archive/PROGRESS_2026-11-25_to_2026-11-25_CM2-UVF13-SLIM.md).
Archived 2026-11-25 (entries N1 rest part A, CM2-SLIM5, CM2-SLIM4b, CM2-UVF13): [archive/PROGRESS_2026-11-25_to_2026-11-25_N1rest-A-SLIM-UVF13.md](archive/PROGRESS_2026-11-25_to_2026-11-25_N1rest-A-SLIM-UVF13.md).
Archived 2026-11-26 (entries CM2-SALE1, N1 rest part B, CM2-UVF14): [archive/PROGRESS_2026-11-25_to_2026-11-25_SALE1-N1B-UVF14.md](archive/PROGRESS_2026-11-25_to_2026-11-25_SALE1-N1B-UVF14.md).
Archived 2026-11-26 (entries CM2-ASSETWARN, N1 (b) re-run of line 14, CM2-PT35b, CM2-PT53): [archive/PROGRESS_2026-11-25_to_2026-11-26_ASSETWARN-N1b-PT35b-PT53.md](archive/PROGRESS_2026-11-25_to_2026-11-26_ASSETWARN-N1b-PT35b-PT53.md).
Archived 2026-11-26 (entries CM2-12W, CM2-46c, CM2-G12b, CM2-SALE2 incl. Amendment 1 and the Early-lot demand entry): [archive/PROGRESS_2026-11-26_to_2026-11-26_12W-46c-G12b-SALE2.md](archive/PROGRESS_2026-11-26_to_2026-11-26_12W-46c-G12b-SALE2.md).
Archived 2026-11-27 (entries CM2-G11, CM2-SLIM run 2, CM2-13W): [archive/PROGRESS_2026-11-26_to_2026-11-26_G11-SLIM2-13W.md](archive/PROGRESS_2026-11-26_to_2026-11-26_G11-SLIM2-13W.md).
Archived 2026-11-27 (entries CM2-PP, CM2-FAST, CM2-FLICK): [archive/PROGRESS_2026-11-26_to_2026-11-27_PP-FAST-FLICK.md](archive/PROGRESS_2026-11-26_to_2026-11-27_PP-FAST-FLICK.md).
Archived 2026-11-27 (entries CM2-SUP, CM2-GATE, CM2-A1, CM2-GATEW, CM2-45, CM2-TUTHOOK): [archive/PROGRESS_2026-11-27_to_2026-11-27_SUP-GATE-A1-GATEW-45-TUTHOOK.md](archive/PROGRESS_2026-11-27_to_2026-11-27_SUP-GATE-A1-GATEW-45-TUTHOOK.md).
Archived 2026-11-28 (entries CM2-SUPQ, CM2-SUPC, CM2-14W, CM2-SLIM run 3): [archive/PROGRESS_2026-11-27_to_2026-11-27_SUPQ-SUPC-14W-SLIM3.md](archive/PROGRESS_2026-11-27_to_2026-11-27_SUPQ-SUPC-14W-SLIM3.md).
Archived 2026-11-28 (entries CM2-SLIM run 4, CM2-UI3M, CM2-UI3D, CM2-UI3 part 1, CM2-UI2, CM2-UI1): [archive/PROGRESS_2026-11-27_to_2026-11-28_SLIM4-UI3M-UI3D-UI3-UI2-UI1.md](archive/PROGRESS_2026-11-27_to_2026-11-28_SLIM4-UI3M-UI3D-UI3-UI2-UI1.md).
Archived 2026-11-28 (entries CM2-43, CM2-14WR, CM2-LEAK22, CM2-HOOKSA, CM2-10D, CM2-10DW, CM2-SLIM8): [archive/PROGRESS_2026-11-27_to_2026-11-28_43-14WR-LEAK22-HOOKSA-10D-10DW-SLIM8.md](archive/PROGRESS_2026-11-27_to_2026-11-28_43-14WR-LEAK22-HOOKSA-10D-10DW-SLIM8.md).
Archived 2026-11-28 (entries CM2-10I batches B1-B3, CM2-10IW, CM2-SLIM run 5, CM2-47): [archive/PROGRESS_2026-11-28_to_2026-11-28_10I-10IW-SLIM5-47.md](archive/PROGRESS_2026-11-28_to_2026-11-28_10I-10IW-SLIM5-47.md).
Archived 2026-11-28 (entries CM2-47D2, CM2-SLIM10, CM2-SLIM run 6, CM2-48, CM2-50a, RELEASE_CHECKLIST Part B evidence): [archive/PROGRESS_2026-11-28_to_2026-11-28_47D2-SLIM10-SLIM6-48-50a-RELCHK.md](archive/PROGRESS_2026-11-28_to_2026-11-28_47D2-SLIM10-SLIM6-48-50a-RELCHK.md).
Archived 2026-11-28 (entries CM2-RC3, CM2-MUSIC, CM2-UICLIP, CM2-RC2, CM2-PARK, CM2-LOTLAY): [archive/PROGRESS_2026-11-28_to_2026-11-28_RC3-MUSIC-UICLIP-RC2-PARK-LOTLAY.md](archive/PROGRESS_2026-11-28_to_2026-11-28_RC3-MUSIC-UICLIP-RC2-PARK-LOTLAY.md).

## 2026-11-28 CM2-UIFIX Nothing cut off, readable headings (tier M, plan incl. Amendment 1)
- Changes: desktop rail inset 6 px (`UiTheme.RailInset`), status line as a Panel plate 44/30 under the chips showing "Plot <n>" (`UiTheme.plotNumber`), headings Nunito Heavy 22 without stroke (`UiTheme.Heading`), Studio hook action `probe` in `UiKit`; docs/UI_STYLE.md updated.
- Checks: stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 801 run, 801 passed, 0 failed (796 + 5); ui_scan 0 (implementer); rojo build PASS.
- Studio (playtester, run now, desktop 1564x730): smoke 13/13. Probe HUD: problems [], checked 11, railLeft 18, statusTop 56 >= chipsBottom 48 + 8, SaveStatus "Playtest A · Plot 1". Lot Manager all 6 tabs problems []. Land heading Nunito Heavy 22, no UIStroke/TitleOutline, TextFits. Shop, Quests, Saves, Team problems [].
- Screenshots: BLOCKED (play capture black, known); the before/after views rest on the probe numbers. Phone and tablet readings: not run, CM2-UIP queue (PC-14).
- Known (not a defect): the Saves window has no close button because it is the modal base layer (`SavePicker.client.lua`); the "Back to game" button appears once `CompanyReady`.
- Own decisions (all minor): viewport from `CurrentCamera.ViewportSize`; statusTop/chipsBottom read from `ChristmasMarketUI/Hud`; problem strings "<path> <kind> <numbers>"; status label keeps `TextTruncate AtEnd` with `TextScaled`.


## 2026-11-28 CM2-V2-SNOW, CM2-V2-HIDE, CM2-SLIM9 (launch item 0c, tier S, no plans, one implementer run)
- SNOW: `GameConfig.Snow` + `snowRate`, new `src/client/Snow.client.lua` (camera-attached emitter, quality gate 1-3 off), GameConfig_Test +1. HIDE: `UiTheme.HudHideGuis` (9), `UiKit.setHudHidden/isHudHidden`, rail button slot 90 and key U, en/de strings, UiTheme_Test +1; hidden rail buttons are reparented into a non-rendering Folder (connections and own Visible survive). SLIM9: test comment and MODEL_INTEGRATION note, no src change.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 836 run, 836 passed, 0 failed; ui_scan 0 hits; rojo default build PASS.
- Own decisions reviewed (all minor): emitter reattached on camera change, Rotation 0-360, Acceleration 0, BrickColor.White().Color, HIDE only while CompanyReady (auto-shows when it turns false), ChildAdded watcher, 9-entry list test.
- Note: Tutorial `lotManagerButton()` finds nothing while the HUD is hidden (button stashed), harmless; HUD probe must be run after showing again.
- Studio: deferred (batch), runs inside CM2-RC4 (texture load, snow, key U, rail shows only "Show HUD", probe 0, SLIM9 warning only in the Trees step); queued in "Studio-Test ausstehend". Not run.

## 2026-11-28 CM2-V2-ORD Recent orders with status (launch item 0c, tier M, plan `docs/plans/CM2-V2-ORD.md`)
- Changes: new `src/shared/OrderStatus.lua` (group, session memory, status), `deliverySummary` adds read-only `groupId`, `createdAt`, `cost` (`wholesaleFor * quantity`, same table `SupplierCart` charges with) and `arrivesIn`, list cap `GameConfig.MaxOpenOrders`; `Supplier.RecentOrders = 4`; `supplierPanelLayout` optional third arg `orderRows`; Supplier tab block (4 rows, title); 4 strings en/de.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 845 run, 845 passed, 0 failed (836 + 9); ui_scan 0 (implementer); rojo default build PASS.
- Security: summary stays `{}` payload, own company only, read-only; no new remote, save field or validation; payload grows by 4 small fields per entry, at most `MaxOpenOrders` entries.
- Own decisions reviewed (all minor): param `clockNow`, `OrderStatus` requires `script.Parent.GameConfig`, non-finite numbers count 0, `renderOrders` at the end of `renderView`, `track` called in `render` after `lastSummary`.
- Studio: deferred (batch), runs inside CM2-RC4 (probe 0, Preparing -> In Transit -> Delivered, save switch clears rows); queued in "Studio-Test ausstehend". Not run.


## 2026-11-28 CM2-V2-HIDE rail fix (tier S, plan `docs/plans/CM2-V2-HIDE.md` incl. Amendment 1; found by the CM2-RC4 Studio run)
- Changes: scrolling desktop rail (`UiTheme.RailScrollBar` 4, `HudLayout.railCanvas`, 130 px buttons while it scrolls, explicit `CanvasSize`, `CanvasPosition` reset), pure `UiTheme.fitsScroll` (bar subtracted once from the frame box) used by `probeGui` and `probeRail` through the UiKit wrapper. Plan A1.3 text corrected to the readings used (y 135 and 490).
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 848 run, 848 passed, 0 failed (845 + 3 tests); ui_scan 0 (implementer); rojo default build PASS.
- Studio (playtester, 924x612, rail 12,166 148x376, canvas 406, scrolls): state reset (bays 4 -> 0 via sell-back), smoke 13/13; HUD probe shown problems 0 (railLeft 18); click HideHudButton at the bottom -> hidden 9/9, problems 0; click Show -> 8 buttons back, problems 0; hover probe 0 (hover state not independently confirmed); key U both ways problems 0; Supplier probe 0. Clicks by instance path.
- Console: error from the tester's own AssistantCommand script (Saves:5 ACTION_PAUSE) and the known ContentId warning; no game error.
- HIDE removed from "Studio-Test ausstehend" (passed). CM2-RC4 stays open: its full run follows on the new HEAD.

## 2026-11-28 CM2-RC4 (tier S, launch item 0c; release candidate `a8c8ef3`, code identical to `24812b3`; `f181bb9`, `ce265b6`, `debc1cb` superseded, not published)
- Run 1 on `ccdcc62`: unit 844/844; full run 80/80 PASS (901 s); soak 8/8 (03a min 57.9 / mean 59.8 FPS, 03b worst 0.000, 04 clean); SNOW emitter and texture OK (`rbxasset://textures/particles/sparkles_main.dds`, live rate 60 = `snowRate(0)`); ORD rows "1 trees · $28 · Preparing order · ETA 0:29" -> In Transit -> Delivered, Supplier probe 0; SLIM9 warning only at step 64 (expected). HUD probe FAILED -> fixed by `24812b3` (HIDE rail fix, smoke 13/13).
- Final run on `a8c8ef3`: unit 847/847; full run `steps=80 pass=79 fail=1 seconds=890 result=FAIL`; the only FAIL is step 37 NPC_WALK (`visit:5 snapped 1 time(s): visit:5 WalkingToQueue@(-16.1,21.0)->(-14.0,23.0)`). Re-run of step 37 PASS ("3 customers walked, paid and left"). Accepted as a known flake (backlog CM2-RC4 note; no server code changed since `ccdcc62`, where 37 passed); follow-up 37d CM2-NPCSNAP. HUD probe shown/hidden/shown problems 0, railLeft 18.
- Checks (reviewer, HEAD `a8c8ef3`): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 848 run, 848 passed, 0 failed. Release build (main session, `../cm2-release` at `a8c8ef3`): `[ART] 61 integrated, 0 pending, 0 failed`, 0 `StudioTestService` instances.
- Known untested: snow quality 1-3 stopping the snow (BLOCKED, MCP cannot set quality); ORD save switch clearing the rows; phone readings of snow, hide HUD and recent orders -> CM2-UIP queue.
- Docs: `docs/RELEASE_CHECKLIST.md` (line 17, B6 step 1) and the backlog (header, "Für dich am PC", Status, Release build, item 0/0c, PC-16) name `a8c8ef3`; CM2-RC4 and item 0c ticked; SNOW, ORD, SLIM9 left "Studio-Test ausstehend" (one "CM2-RC4 residual" line stays).

## 2026-11-28 CM2-VIBE1 Light and colour pass (tier M, plan `docs/plans/CM2-VIBE1.md`)
- Changes: `GameConfig.Lighting` (Static, Day, Night; `DayCycle.NightOutdoorAmbient` moved into it, no other reader), pure `shared/LightingBlend.lua`, `DayNight.client.lua` blends Lighting plus four `CM2*` effects by `nightBlend` (write only on > 0.001 change; Bloom and SunRays off at quality 1-3), identical `Lighting` node (Technology Future, shadows) in `default.project.json` and `release.project.json`.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 855 run, 855 passed, 0 failed (includes `LightingBlend_Test` and the 2 project-file checks); `rojo build` default and release both OK; `release.project.json` still ignores `StudioTestService`.
- Implementer own decisions (minor, allowed): require path, only colour arrays rounded, two-way key assert, `table.clone`, colours 4 decimals.
- Studio: deferred (batch), runs inside CM2-RC5 (client readings at ClockTime 14 and 22, NightLight, snow rate 60, step 61, probe 0; note the `rojo serve` Technology caveat). Not run, nothing claimed.
- Studio finding (batch run 2026-11-28, live `rojo serve`): base lighting values blend correctly (day Ambient 90,95,110, OutdoorAmbient 150,145,140, Exposure -0.15; night 60,70,100, 70,80,110, 0.35; step 61 NightLights on at night). The Lighting children CM2Atmosphere, CM2ColorCorrection, CM2Bloom, CM2SunRays and Brightness 2.2 are not applied in that session (DayNight warns "Lighting.CM2... missing"); `rojo build default.project.json` contains them (known rojo-serve caveat, the release build carries them). RC5 must verify them in a place built with `rojo build` (or after restarting `rojo serve`); queue line updated.

## 2026-11-28 CM2-VIBE2 Dense forest wall and warm lot ground (tier M, plan `docs/plans/CM2-VIBE2.md`)
- `MapLayout`: reserve of 4 rows ForestClusterA per lot (60 trees), 96 plot-gap firs, `WallBack`/`WallWest`/`WallEast` near walls, 8 foreground firs, far zones at scales 1.45-1.75; ForestFir 116, ForestClusterA 140, ForestClusterB 20, RockCluster 24. Lot ground and expansion pad use palette `LotStraw` (206,172,116, Sand). Values and the VIBE5 bound (fir w <= 8.82): MODEL_INTEGRATION "Forest wall (CM2-VIBE2)".
- Orchestrator-accepted deviations: map triangle cap 290,000 (measured 285,540; 533 models, 1,794 MeshParts), foreground trees at the approach road, square side and north-east, straight-on sight-line projections (max gap 1.89 < 2.0), fir width constraint for VIBE5. Own decisions (minor): local `RESERVE_ROWS`, extra `sightGap` test (+7), `FAR_SCALES`, BK zone order, test helpers, rounded RGB compare.
- Checks (reviewer, final tree with VIBE3): stylua PASS; selene 0/0/0; headless 862 run, 862 passed, 0 failed; ui_scan 0 hits; `rojo build` default and release OK; `art.luau verify` 67 integrated, 0 pending, 0 failed.
- Studio (fresh Play, gates: 533 pieces, palette keys, 6 models): step 56 PASS (pieces 533, overlaps 0, fps 60); 57 PASS (hidden 0,1,2,3,4,4,4; LotGround 6/6 rgb 206,172,116 Sand; expansion pad same colour); 37, 40, 59, 66, 69, 73 PASS; 21 PASS ("67 blender models ... 0 failed"); 61 PASS (63 lights). No failed or blocked step.

## 2026-11-28 CM2-VIBE3 Bush, grass tuft and stump art (tier MODEL, quality B, plan `docs/plans/CM2-VIBE3.md`)
- Six original Blender models with build scripts, `.blend`, previews and `.rbxm`: `Environment/BushA` 320/360 tris, 3 MP; `BushB` 240/280, 3; `BushC` 160/200, 3; `GrassTuftA` 54/80, 1; `GrassTuftB` 66/80, 1; `Stump` 254/260, 3. Uploaded through Open Cloud and normalized (asset version 2). Palette keys `BushGreen`, `BushGreenShade`, `GrassDry`. Sizes, colliders and the placement contract for CM2-VIBE3W: MODEL_INTEGRATION "Greenery (CM2-VIBE3)"; round changes: DECISION_LOG.
- Renders: `assets/art/previews/Environment/*.png` (three-quarter view). Rounds: bushes 2, tufts 1, stump 3. Self-review against `docs/art/quality-reference/` (tier B), all 7 points PASS (flat-shaded facets, lumpy lobes with light, shade and snow, closed silhouettes, natural greens, ground pivot at the footprint centre, front -Y, budgets held).
- Checks (reviewer, final tree): stylua PASS; selene 0/0/0; headless 862/862 passed; `art.luau verify` 67 integrated, 0 pending, 0 failed; `art_pipeline.luau` 22/22; `rojo build` default and release OK.
- Studio (batch run 2026-11-28): the plan's steps 1-2 PASS (6 models present, `art.luau`/step 21 "67 blender models ... 0 failed"). No world wiring (CM2-VIBE3W).

## 2026-11-28 CM2-VIBE3W Greenery and string lights in the world (tier M, plan `docs/plans/CM2-VIBE3W.md` incl. Amendment 1)
- Roadside `MapLayout.GREENERY` (26 north entries, 52 pieces, group "Greenery", no shadows); per lot `LotArt.GREENERY` 16 slots built as `LotGreenery` (bush fallback `MapWorld.bushFallback`); tufts never collide. String lights: `LotArt.railBulbs`/`gateBulbs`, `LotFence.StringLights` (art branch) and `LotGate.StringLights`, `NightGlow` tag switched Neon at night by `DayNight.client.lua`, 2 PointLights per fenced lot. New caps 310,000 tris / 2,100 MeshParts / 700 models (the cap covers map + lot greenery; lots, HQs and vehicles, 2,501 MeshParts in the whole world, were never in it).
- Checks (reviewer, working tree with the modeler's in-progress VIBE5 art untouched): stylua PASS; selene 0/0/0; headless 869 run, 869 passed, 0 failed; ui_scan 0 hits; `rojo build` default OK. Own decisions reviewed (all minor): softenTuft, shared bulb builder, require graph, GREENERY_CODES, types, route test count, boxGap helper.
- Studio (playtester, fresh Play, gates PASS): smoke + steps 20/20 PASS. Step 56 pieces 585, overlaps 0; 59 bulbs 125 (L0) / 155 (L3) = 5 x (25 + 2L); 61 + 67 night lights; 66, 37, 40, 41, 73 PASS; LotGreenery 16 x 6, roadside Greenery 52, all tufts non-colliding; bulbs day SmoothPlastic with 0 PointLights, night Neon 358 bulbs with 4 PointLights; MeshParts map + greenery 2,012 vs budget 2,054 / cap 2,100. Triangles not measurable in Luau (planned figures only). Expansion 1 -> 2 not run (step 59 covers the bulb counts at every level).

## 2026-11-28 CM2-VIBE5 batch B1 Forest and village tree art (tier MODEL, plan `docs/plans/CM2-VIBE5.md` incl. Amendment 1)
- Four models rebuilt (`Environment/ForestFir`, `ForestClusterA`, `ForestClusterB`, `VillageTree`, asset.json v3, re-uploaded): 221/240, 950/1000, 698/700 and 2,598/4,000 tris; W x L x H 8.75 x 8.67 x 16.0, 21.83 x 20.23 x 28.0, 14.08 x 13.11 x 20.0, 29.89 x 29.89 x 48.0 (all inside the plan bounds). Before renders: `assets/art/previews/vibe5-before/` (18); after: `assets/art/previews/Environment/`.
- Checks (reviewer): stylua PASS; selene 0/0/0; headless 869 run, 869 passed, 0 failed; `art_pipeline.luau` 22/22; `rojo build` default and release OK; `art.luau verify release.rbxlx` 67 integrated, 0 pending, 0 failed; `art.luau doctor` exit 0.
- Own decisions (modeler, reviewed; DECISION_LOG "CM2-VIBE5 batch B1"): fallback (a) for ClusterA fir 5, `flat_y_tiers=2` for ClusterB fir 3, snow values inside the fix ranges.
- Studio: deferred (batch), the forest art swap is visible only; queued as a RC5 line (step 56 overlaps 0, step 21 count 67 with the new art). Not run, nothing claimed. B2 (12 sale trees) and B3 (2 special trees) follow; backlog item not ticked.

## 2026-11-28 CM2-VIBE5 batch B2 Sale tree art (tier MODEL, plan `docs/plans/CM2-VIBE5.md` incl. Amendment 1)
- Twelve sale trees rebuilt (`Trees/{DouglasFir,FrasierFir,NobleFir,BlueSpruce}/{Small,Medium,Large}`, asset.json v3, re-uploaded, previews in `assets/art/previews/Trees/`): tris DouglasFir 638/708/778, FrasierFir 714/904/996, NobleFir 506/560/614, BlueSpruce 770/856/942 (bounds 800/1000/1200), 7 MeshParts or fewer, size within +-10 %. Palette keys `NeedleLushGreen/Sage/Blue` plus Shades.
- Checks (reviewer): stylua PASS; selene 0/0/0; headless 869 run, 869 passed, 0 failed; `art_pipeline.luau` 22/22; `rojo build` default and release OK; `art.luau verify release.rbxlx` 67 integrated, 0 pending, 0 failed; `art.luau doctor` exit 0.
- Modeler tuning (reviewed, DECISION_LOG "batch B2"): FrasierFir Small p 7, SNOW_OVER 0.03, DouglasFir snow 0.27, NobleFir trunk height default. No B3 output staged.
- Studio: deferred (batch), queued with B1 as a RC5 line (step 64 TREE_ART). Not run, nothing claimed. B3 (2 specials) follows; backlog item not ticked.

## 2026-11-28 CM2-VIBE5 batch B3 Special tree art, task complete (tier MODEL, plan `docs/plans/CM2-VIBE5.md` incl. Amendment 1)
- Two specials rebuilt (`Trees/FrostcrownFir/Large`, `Trees/HollyberrySpruce/Large`, asset.json v3, re-uploaded): 1,158/1,600 tris, 7 MP, 6.41 x 6.50 x 10.4 and 1,542/1,600, 6 MP, 6.52 x 6.51 x 10.4; heights exact, pivot, collider, `TreeBase` and names unchanged. Previews in `assets/art/previews/Trees/`.
- Checks (reviewer): stylua PASS; selene 0/0/0; headless 869 run, 869 passed, 0 failed; `art_pipeline.luau` 22/22; `rojo build` default and release OK; `art.luau verify release.rbxlx` 67 integrated, 0 pending, 0 failed; `art.luau doctor` exit 0.
- Own decisions (modeler, reviewed; DECISION_LOG "batch B3"): Frostcrown snow 0.24 (plan 0.60), Hollyberry 0.32 (plan 0.40) for a green/blue-dominant read, as in B2; no budget fallback.
- Studio: deferred (batch), RC5 line extended (step 64 TREE_ART incl. the 2 specials, step 21 count 67, step 56 overlaps 0). Not run, nothing claimed.
- CM2-VIBE5 ticked: B1 27c8a37, B2 21343dd, B3 f53ae47.

## 2026-11-28 CM2-RC5FIX Phase A: instruments, diagnosis pending (tier L, plan `docs/plans/CM2-RC5FIX.md`)
- Phase A instruments only: `StudioTestService` `measureWindows`/`stat` (npcLoadTest refactored, same fields), async `perfProbe` (hides restored in reverse inside `pcall`), `npcRouteProbe`; step 37 vanish detail (lastSeen), step 64 covers 14 combos incl. FrostcrownFir and HollyberrySpruce, step 61 wording aligned (DayNight header, MODEL_INTEGRATION, VIBE3W).
- Checks: `stylua --check src tests` OK; `selene src tests` 0/0/0; headless 871 run, 871 passed, 0 failed (previous 869 + 2); ui_scan 0 hits; `rojo build` default and release OK. Release has 0 StudioTestService instances and no `perfProbe` text (`release.project.json` globIgnorePaths); the hook installs only under `RunService:IsStudio()`.
- Studio: Phase A matrix (M0-M6, route probe, step 37 x3) runs next; not run, nothing claimed. No P or D row selected yet; nothing ticked.

## 2026-11-28 CM2-VIBE4a Cream style kit (tier M, plan `docs/plans/CM2-VIBE4a.md`, branch `ui/vibe4`)
- Changes: cream/beige `UiTheme` palette (new `Selected`, `SandHover`), Builder Sans, 1 px strokes, `UiStyle.hoverFill`, UiKit hover/press fill swap (Primary to Header, Sand to SandHover), Muted text on disabled fills, flat `headerBand` with `HeaderRule`, close buttons Sand, selected fills `Selected`, claim actions Primary, WorldLabels billboard cards; PRODUCT_SPEC "UI look" and vibe item (5) updated.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 856 run, 856 passed, 0 failed; `ui_scan` 0 hits in 25 client files; `rojo build` OK; `grep Colors.Red` shows only destructive buttons and the two invalid-ghost colours.
- Implementer own decisions (minor, allowed): `Gold` dropped from the shaded-fill contrast loop (never a text fill), extra contrast pairs (DarkText on Selected, SandHover, Disabled; GoldText on Selected), `HeaderInset == 2` assert, local renames GOLD to SELECTED/PRIMARY, private hover helpers.
- Known edge: `setEnabled(button, false)` without a fill while hovered keeps the hover colour (no caller does this).
- Studio: deferred to the CM2-RC5 queue. Not run, nothing claimed.

## 2026-11-28 CM2-VIBE4b UI v2 assets: 54 Figma PNGs, Open Cloud upload, `UiAssets` (tier M, branch ui/vibe4)
- Changes: `assets/ui/` (54 PNGs, manifest, `uploads.json`, README, crop_sheet.py, spec and SVG sources), `tools/ui/ui_assets.luau` + `lib/Pipeline.luau` (check, upload, generate, status), `OpenCloud.upload` `kind` parameter and `imageIdFromDecal`, generated `src/shared/UiAssets.lua`. PRODUCT_SPEC "UI look" and "Vibe pass" (5) updated. Nothing on screen changes yet.
- Upload (implementer, own PC): 54/54 Decals, 54 Image IDs, all moderation Approved; no id 0 in `UiAssets`; no `rbxassetid` in `src/client`.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 859 run, 859 passed, 0 failed (856 + 3); `tests/tools/ui_assets.luau` 7/7; `art_pipeline.luau` 22/22; `ui_assets check` ok (54 pieces); rojo build PASS.
- `status` (Asset Delivery) not re-run by the reviewer; the upload run reported all Approved.
- Studio: deferred to the CM2-RC6 queue (no runtime change; part c uses the pieces).
- Own decisions (all minor): description from `artPath = "UI v2 <name>"` (step 2 over the Data section); a matching sha with a null imageId only resolves the id; `upload` stops at the first failure; `--!strict` header on the generated module; testable logic in `tools/ui/lib/Pipeline.luau` (extra file).

## 2026-11-28 CM2-VIBE4c v2 tokens, FredokaOne and the skin kit (tier M, branch ui/vibe4)
- Changes: `UiTheme` (v2 palette, fonts, radii, `Skin`), `UiStyle` (`outlined`, `buttonSkin`, `pieceLip`, Valid light text), new `UiSkins` (PreloadAsync, ready state), `UiKit` (`skin`, text proxy `KitText`, pressed image plus 2 px text shift, `setCardKind`, `setButtonKind`, toast fade, probe skips `KitTextOutline`, hook action `skins`), tests.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 862 run, 862 passed, 0 failed (859 + 3); `ui_scan` 0 hits in 26 client files; rojo build PASS.
- Reviewer fixes: a TextTransparency set on a skinned button (SupplierTab dims disabled buttons) moves to the proxy and the target stays at 1 (no double text); a disabled skin shows Muted text, undimmed and unoutlined (row.sell is Primary and disabled without a fill).
- Own decisions (minor): `HOVER_FILLS` + Header, Valid, SandHover, Cream; KitCompact read from the target; private helpers; hover tint applied inside skin apply; `setCardKind("tint")`; `UiSkins.start()` at UiKit require; hook `skins` returns `UiSkins.report()`; setEnabled clears pressed; a skin sets target `TextTransparency = 1`.
- No headless test for the UiKit guards (needs Roblox instances); covered by the Studio playtest.
- Studio: deferred to the CM2-RC6 queue. Not run, nothing claimed.

## 2026-11-28 CM2-VIBE4d festive windows and image icons (tier M, branch ui/vibe4, incl. Amendment 2026-11-28)
- Changes: `UiTheme` (`Festive`, `Icon`, `festiveOutset`, `TabDef.icon`, manager and dialog top +22 px plaque overhang), `UiKit` (`festive` frame/snow cap/garland, window and shadow images, `headerBand` with `TitlePlaque`, `setIcon`, `setIconAccent`, `iconBadge`, `snowCap`, `cornerClose`), `closeGlyph`, 10 call-site files, Lot Manager tab icons.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 868 run, 868 passed, 0 failed (862 + 6); `ui_scan` 0 (implementer); rojo build PASS.
- Own decisions: public `UiKit.cornerClose` (accepted, call sites need it); desktop test expectations changed (manager y 94 to 116, 960x542 box 168,116,780,414); Picker test now 1564x724 with a lower bound of two rows plus one gap (weaker than before, see follow-up 5).
- Follow-ups for the planner: (1) footers holding only Close show an empty strip on desktop; Team/Finder lose the Close slot; (2) plaque lower half overlaps the header row (Shop BoostLine), PlotPicker not shifted for the overhang; (3) phone Lot Manager 100 px tab column may wrap "Employees" with the icon; (4) skin attribute `KitCompact` for `sliceScale` on targets is never set; (5) Picker test expectation was relaxed beyond the plan's rule.
- Studio: deferred to the CM2-RC6 queue. Not run, nothing claimed.

## 2026-11-28 CM2-VIBE4e HUD: status sign, rail tiles, mini cards, toast (tier M, branch ui/vibe4, incl. Fixes from VIBE4d F1-F5)
- Changes: `UiTheme` (chip widths, `clockText`, `MiniCard`, `miniCardBoxes`, `Festive.plaqueClear`, footer heights), `Localization` keys, `UiKit` (rail tiers and icons, active state, `pressRail`, `clearIcon`, single `KitCompact` source via `guiCompact`), `UiController` (sign, clock, mini cards), `WorldLabels` toast pill, 8 rail call sites, TeamPanel button sizes, Lot Manager compact tabs without icons.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 873 run, 873 passed, 0 failed (868 + 5); `ui_scan` 0 hits; rojo build PASS; `GetAttribute("KitCompact")` only in `guiCompact`.
- Own decisions (accepted, minor): shared wood-ring options table, Advent rail button found by path, `DayLabel.AutoLocalize` false, UICorner on LotStatusLabel, toast `card()` then `pill`, `pressRail` without click sound, `RailIcon` attribute, rail labels `teamButton`/`finderButton` shortened.
- Open: (a) long rail labels beside the icon on the 118 px compact rail, Studio probe only; (b) the toast badge does not fade with `animateToast` (needs a recursive fade of the badge parts; follow-up for VIBE4f).
- Studio: deferred to the CM2-RC6 queue. Not run, nothing claimed.

## 2026-11-28 CM2-VIBE4f Placement bars: segmented sizes, toggles, stepper, one primary action (tier M, branch ui/vibe4)
- Changes: `UiTheme.stockingBarLayout` (11-cell single row, 6-unit two rows, desktop frame 12 px up), `Localization` keys, `StockingMode` (S/M/L segments, wells, Row/Return toggles, icon-only spacing stepper, R key cap, plaque, waiting count, info icon), `BreakAreaMode` (SizeSmall, icons, plaque), tests.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 876 run, 876 passed, 0 failed (873 + 3); `ui_scan` 0 hits; rojo build PASS.
- Own decisions (accepted, minor): KeyCap sibling of Rotate, `UiKit.clearIcon` on compact, `restyle` helper only on state change, ListWell flat fallback for wells and key cap.
- Reviewer fixes (main-session decisions): F key restored as "next size with trees" (`nextSize`, wraps, no-op if none); GapDown/GapUp icon-only (`IconCenter`, empty text); `stockingStoreHint` en/de updated to "Return tree" / "Baum zurück". Unused `stockingHeader*`, `stockingSize` keys stay.
- Studio: deferred to the CM2-RC6 queue. Not run, nothing claimed.

## 2026-11-28 CM2-VIBE4g Window contents: Lot Manager tabs, Supplier badge/chip/well/cart card, selected states, tutorial bar (tier M, branch ui/vibe4)
- Changes: `UiTheme.supplierRowLayout` badge/chip (drop rules at 140 px text), demand keys en/de, caramel Lot Manager tabs and compact cash pill, Supplier rows (tree badge, demand chip, step well, `CartCard`), `setSelected` in Pricing auto, Shop, Saves, Team and Find players, caramel claimable day, festive tutorial bar with info icon, tests.
- Checks (reviewer): stylua PASS; selene 0 errors, 0 warnings, 0 parse errors; headless 879 run, 879 passed, 0 failed (876 + 3); `ui_scan` 0 (implementer; literal-colour grep of the diff clean); rojo build PASS.
- Own decisions (accepted, minor): demand keys removed from the "composed UI texts are single keys" nil-list in Localization_Test (the plan adds them), `UiKit.textOn` for the day text, `setCardKind` for the chip only on change.
- Reviewer fix: StockingMode GapDown/GapUp show a "-"/"+" glyph until their icon image `IsLoaded` (never a blank control).
- Open for the RC6 Studio run: `CartCard` (row box grown 6 px, x -6) must not clip at the page edge.
- VIBE4 complete headlessly; Studio: deferred to the CM2-RC6 queue. Not run, nothing claimed.
- CM2-VIBE4 merged to main at 9efa8ee (origin/main dda1f6a merged into ui/vibe4; headless 895/895, ui_scan 0, release art verify 0 pending 0 failed); Studio steps of VIBE4b-g queued for CM2-RC6.
