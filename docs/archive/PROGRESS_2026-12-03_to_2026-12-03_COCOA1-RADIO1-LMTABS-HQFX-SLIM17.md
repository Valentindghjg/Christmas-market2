# Progress archive 2026-12-03 (CM2-COCOA1, owner phone reading RC7, CM2-RADIO1, CM2-LMTABS, CM2-HQFX, CM2-SLIM run 17)

## 2026-12-03 CM2-COCOA1 Hot chocolate vending machine (tier L, plan `docs/plans/CM2-COCOA1.md` + Amendment 1; code `9c0847f`)
- Schema 28 `cocoaMachine` (27 -> 28 false, legacy path, validate, normalize drops extra machine placements without touching `decorInventory`); `Cocoa.Buy {}` (members, idempotent, one debit $2,500, `AlreadyOwned`, `UnknownItem` without the model); cup roll and `npcCocoaBuy` once per visit id, flat $25 never multiplied; arrival boost on a separate extra credit inside the room and parking limits.
- NPC: `WalkingToCocoa` / `DrinkingCocoa` (timeouts, give-up, max-visit excludes the detour); the cup is dropped on every exit from drinking (Amendment 1); Cocoa step 96; headless tests: seeded rate in [0.22, 0.28], day boost 100 to 110, night ratio, caps.
- Check: `CHECK PASS stylua=ok selene=ok tests=1291/1291 rojo=ok` (reviewer rerun; plan expected 1291); ui_scan 0 (implementer).
- Studio (playtester): smoke 13/13; step 92b PASS (skips the machine); step 96 PASS (Art; bought -$2500 once, replay `DuplicateRequest`, `AlreadyOwned`; buyer at 1.33 studs, cup, +$25, browsed, left; skip no cocoa state; picked up, owned after rejoin); full run `steps=102 pass=102 fail=0`, 1759 s; soak 8/8 (03a min 56.2 FPS); cup parts CanCollide/CanQuery/CanTouch false, Massless true.
- Open: 96 (g) look capture BLOCKED (screen_capture renders the 3D world black); stays queued in "Studio-Test ausstehend".
- Docs: DECISION_LOG R1-R7, backlog COCOA1 and DECO2d ticked, index rows removed and renumbered.

## 2026-12-03 Owner reading on a real phone, live build RC7 (PC-14 phone part; CM2-SUPP, CM2-UIP)
- Owner, 2026-12-03 about 09:20 (relayed by the base chat): „Auf dem Handy passt alles“. Device: the owner's own phone (real device, not the Studio emulator). Build: the live place, RC7 `8033c74` (version 320; nothing newer published). A visual owner reading: no viewport size, `probe` or 44-px values were measured; it counts as the owner reading on a real device for the phone layout of the UI that RC7 contains.
- Live rule: RC7 holds commits up to 2026-11-29 01:17 CET (checked with `git merge-base --is-ancestor`); everything committed later is not live.
- Covered (UI in RC7): SUPP (b) CM2-SUP supplier panel, (d) CM2-A1 advent calendar, (e) CM2-45 event panel, (f) CM2-GATEW name board and the CM2-14W `#n` label; the CM2-UIP phone part: CM2-UI1, UI3M, UI3D, VIBE4 phone looks, RAILSKIN, UIPOLISH mini cards, RC4 residual phone looks.
- Ticked: 18a CM2-SUP, 18a1 CM2-SUPC, 18a4 CM2-SUPP, 19 CM2-A1, 20 CM2-45. Queue entries SUP, A1, 45, GATEW, UI3M, UI3D removed; 14W, UI1, RAILSKIN, UIPOLISH, RC4 residual narrowed.
- Not covered: SUPP (c) tutorial target move (not a layout reading; queue entry CM2-TUTHOOK, desktop); the 14W 6-plot facing (queue, desktop); SUPP (h) German locale (CM2-43, line 22 stays open); the tablet part of CM2-UIP (PC-14 narrowed to the tablet); all UI committed after 2026-11-29 (UIHALF, PLACEBAR, UICENTER, LMFIX, PCMENU, LMSTYLE, NOLAYOUT, PLACEICONS, ADVTILE, ADVART, UIREF-LM/LMb/LMc/HUD, PLAQUE, SAVESTAT, SPAWNb, KID3/b/c, OFFERPOP, ONB3B/4/5/6/7, DECO1/3, COCOA1, NET1/3/4, BREAKART, STORM, PEDS) → CM2-RC10 live check (8), the owner's real-phone check after the Sunday publish (filed into PC-31).

## 2026-12-03 CM2-RADIO1 HQ radio picks the music (tier L, plan `docs/plans/CM2-RADIO1.md` + Amendment 1; code `a473c13`)
- `Settings.SetMusicTrack {track}` (0 Off, 1-4; shared music-volume bucket), profile field `musicTrack` (nil = rotation, no VERSION bump), attribute `MusicTrack`; `RadioPrompt` (key R) at the HQ `Radio` attachment; `Radio.client.lua` picker; Music playback by mode; A1 music group volume set directly (tween removed).
- Check (reviewer rerun): `CHECK PASS stylua=ok selene=ok tests=1303/1303 rojo=ok` (plan expected 1303); ui_scan 0 (implementer).
- Studio (playtester): smoke 13/13 twice; 1a, 2, 3 (picks 1-4), 5 (rejoin), 1b (levels 2-4, A3) and 4 (A4 volume = `musicVolume` = channel 0.5, playing "" after Off) PASS; first run's 4 FAIL (group volume 0) fixed by A1. No [ChristmasMarket2] errors.
- BLOCKED: `trackVolume` stays 0 while `Track_n` plays (tweens frozen in that Studio session, A4); picker screenshots and phone fit (1x1 viewport); two-client visitor check (one client; owner client saw every other plot's prompt disabled = A5 partial PASS, headless "keeps other players' choices").
- RC10 live checks queued in "Studio-Test ausstehend" as "RC10 live": by-ear track and rotation audibility on a real device; two-client visitor check; picker phone readings.
- Owner: the owner's Studio save sits at radio Off (`MusicTrack` 0); pick a track at the radio (no reset to the rotation exists, out of scope). Follow-up not filed (plan: "not filed here"): 3 own radio icons (bells, snowflake, crossed speaker) to replace `music`, `tree`, `close`.
- Docs: backlog RADIO1 ticked, index row removed and renumbered.

## 2026-12-03 CM2-LMTABS Catalog and Analytics tiles in the Lot Manager (tier M, plan `docs/plans/CM2-LMTABS.md`; code `b98b792`)
- Six tiles in the OBSERVED order (Supplier, Catalog, Pricing, Employees, Land, Analytics); `LotStatsView` (pure texts from `Company.GetSummary`, nil-safe, de+en keys), `StatGrid` (pooled cells, `UiTheme.statGridLayout`), thin `CatalogTab`/`AnalyticsTab`; no remote, save or server change.
- Check (reviewer rerun): `CHECK PASS stylua=ok selene=ok tests=1311/1311 rojo=ok` (plan expected 1311); ui_scan 0 (implementer).
- Studio (playtester, run early): smoke 13/13; `openmanager Catalog` and `Analytics` ok; Catalog prices and Analytics 6 values equal the summary (0 diffs); desktop UI probe 0 problems (22 checked); tab column 6 tiles 228x68.4 px.
- BLOCKED: screenshots (`screen_capture` timeout); 1920x1022, 844x390 and 667x317 (no window-size emulation); queued in "Studio-Test ausstehend" (phone part in the RC10 phone check).
- Own decisions accepted: `num` also rejects +-inf; Catalog falls back to the "tree" icon (no `icon_catalog` in UiAssets); `run.luau` maps `LotStatsView` (needed for the headless require).
- Owner note: the Studio console showed "Assistant plugin version changed ... Please restart Roblox Studio".
- Docs: backlog LMTABS ticked, queue and index updated (row removed, rows renumbered 1..45; duplicate and missing numbers fixed); PROGRESS archived NET4, 45c, DECO2d (`935df22`).

## 2026-12-03 CM2-HQFX Chimney smoke and warm light at the HQs (tier M, plan `docs/plans/CM2-HQFX.md`; code `0b87814`)
- Client-only `HqFx.client.lua`: one scan per second over `StarterSalesTent` models creates `HqSmoke` (at `ChimneySmoke`) and `HqWarmLight` (at `WarmLight`, no shadows), gated by distance 200 and quality >= 4 (0 = Automatic); `GameConfig.HqFx` and `hqFxOn`; MODEL_INTEGRATION bullet and TEST_PLAN line written.
- Check (reviewer rerun): `CHECK PASS stylua=ok selene=ok tests=1313/1313 rojo=ok` (plan expected 1313); ui_scan 0 (implementer).
- Studio (playtester): smoke 13/13; HQ 4 and HQ 3: smoke enabled (rate 3), light enabled, Shadows false, no duplicates; HQ 1: light on, no smoke; camera 1993 studs away: 0 enabled / 6 disabled after 2.5 s; cleanup HQ 1 and `HqFxStudioOff` cleared; no HqFx console errors.
- BLOCKED: FPS on vs off (`RenderStepped` did not fire during MCP calls) and all screenshots (`screen_capture` timeout, no phone emulation); queued in "Studio-Test ausstehend" (on-device look and frame rate in the RC10 live/phone check).
- Own decisions: none beyond names. Docs: backlog ticked, queue and index updated (row removed, rows renumbered).

## 2026-12-03 CM2-SLIM run 17 (tier S, standing plan `docs/plans/CM2-SLIM.md`; docs only)
- DECISION_LOG: owner entries 2026-11-29..12-01 moved verbatim to `docs/archive/DECISION_LOG_2026-11-29_to_2026-12-01_owner.md` (80,017 to 44,909 B), pointer section with the headings kept; BACKLOG: 12 long done entries (RC8, NET1-4, PEDS, NET4FIX, DECO1, DECO2a-d, DECO4a-c) moved verbatim to `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`, one `[x]` line each (79,163 to 71,061 B).
- Check (reviewer): every removed line found in its archive (grep -vxFf: 0 missing in the log; 0 missing in the backlog except the two replaced header lines); 44 open tasks = 44 index rows; no open entry removed. `CHECK PASS stylua=ok selene=ok tests=1313/1313 rojo=ok`.
- Not run: the Find step (dead files and code), because of the code freeze. Studio: not applicable (docs only).

