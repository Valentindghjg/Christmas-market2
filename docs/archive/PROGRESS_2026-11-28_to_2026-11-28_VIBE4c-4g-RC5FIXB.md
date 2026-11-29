# Progress log archive: CM2-VIBE4c, 4d, 4e, 4f, 4g, CM2-RC5FIX Phase B (2026-11-28)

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

## 2026-11-28 CM2-RC5FIX Phase B (tier L, plan `docs/archive/plans/CM2-RC5FIX.md` Amendment 1)
- Changes: C1 `StudioTestService.serverWorkOk` + `npcLoadTest` `serverWorstMs`/`serverOk`, soak 03a gates on server physics + heartbeat <= 16 ms (FPS reported, not gated); C2 `ParkingWorld` puts `CarPark_Sign` and `CarPark_Lamp_*` parts into `LotStructure`; C3 step 41 gap >= 2.5; D4 step 37 flake recorded (DECISION_LOG "CM2-RC5FIX Studio FPS vs server work"); no a8c8ef3 comparison run.
- Checks (reviewer, Phase B files only in a temp worktree at HEAD, because UISKIN files sit in the working tree): stylua OK; selene 0/0/0; headless 896 run, 896 passed, 0 failed (895 + 1); `rojo build default` OK.
- Studio (Haiku playtester, place 92354134900807, Play): smoke 13/13; `npcRouteProbe` all plots 1986 samples, vibeHits 0, hits []; step 41 x3 PASS (gaps 3.0, 3.2, 3.4); soak 10 min 8/8: 03a "spawned 24, peak 24, staff 12 (peak 14), 12 windows, min 38.5 FPS, mean 52.2 FPS, snaps 0, left 0, server worst 6.7 ms (gate 16)", 03 600 s 0 mismatches, 03b, 04, 05 PASS. Full run: CM2-RC5.
- Console: DayNight "Lighting.CM2SunRays/CM2Atmosphere/CM2Bloom/CM2ColorCorrection missing" (known rojo-serve Lighting limit, release build has them); "ContentId rbxassetid://203785492 failed: Asset type does not match requested type" x6 (unrelated, observed).
- Follow-up note (not changed): `tests/studio/Playtest/Steps/Map.lua:217` still gates on 55 FPS (server heartbeat), which Amendment 1 does not mention; if it shows in Studio, the planner decides. If devices show low FPS, the first lever is `Lighting.Technology` "ShadowMap".
