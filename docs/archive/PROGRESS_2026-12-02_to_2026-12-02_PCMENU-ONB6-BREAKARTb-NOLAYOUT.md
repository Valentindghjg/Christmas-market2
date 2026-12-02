# Progress log archive: CM2-PCMENU, CM2-ONB6, CM2-BREAKART (b), CM2-NOLAYOUT (2026-12-02)

## 2026-12-02 CM2-PCMENU Lot computer menu as a centred Lot Manager-style panel (tier M, plan `docs/plans/CM2-PCMENU.md`; code `4f8c6a5`)
- Done: `UiTheme` `ComputerMenu`, `computerMenuLayout` (centred, reflowing grid), `computerTileArt`, `findByPath`; `UiKit` tray becomes a window (title band, corner close, ButtonB at High priority only while open, menu tiles with a `TileArt` slot over the glyph fallback; rail and HUD hide while open); `Tutorial` lookup via `findByPath`; `computerMenuTitle` (en, de). `computerTrayLayout`, tray garland and the list-style Close nav are gone.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1063/1063 rojo=ok (1060 + 3 new); `lune run tests/tools/ui_scan.luau` 0 hits. Backlog (a)-(c) proven headless; no save, money or remote change.
- Rulings: Settings tile opens the Settings page (Saves, Team, Finder, Music, Back); Escape stays Roblox's menu. `tile_lotmanager`/`tile_settings` art not in `UiAssets.Pieces` yet, so glyphs show until CM2-ADVTILE. `computerClose` key is now unused (left).
- Studio: deferred (batch). Not run; P1 (desktop, PC-22) and P2 (phones, PC-14) queued in "Studio-Test ausstehend". Nothing is claimed.
- Bookkeeping: ticked, row removed from `docs/BACKLOG_INDEX.md` (73 rows), CM2-ONB6 now `ready`.

## 2026-12-02 CM2-ONB6 Welcome gift for first joins in the ad window (tier L, plan `docs/plans/CM2-ONB6.md` incl. Amendment 1, PC-27 = A; code `73daba2`)
- Done: `shared/WelcomeGift` (window [1796414400, 1796587200), guard, eligibility), `GameConfig.WelcomeGift`, `welcomeGiftAt` validated in `SaveProfile` (no version bump), `SaveSlotService` mark/revert/read, `WelcomeGiftService` (server-only, per save activation, no remote, once guard written before the grant, reverted only on a refused grant), `Notify` toast `welcomeGiftToast` (en, de), `AdventSnowman` into the active save, Studio-only overrides inert live.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1085/1085 rojo=ok (1063 + 22 new; the plan's 1073 was based on baseline 1051).
- Studio (playtester, Edit mode, Rojo synced, byte counts equal): `runPlaytest {mode="full"}` 88/88 PASS (1095 s), incl. step 87 WELCOME_GIFT (+1 snowman at activation, cash and reputation unchanged, `AlreadyGranted`, kept once across rejoin, end and start-1 `NotEligible`) and step 86 STORM_SALE (calm x1, storm x2, after end x1). Studio unit runner 1081/1081 against headless 1085: the 4 case difference was not investigated. Console: known warnings only.
- Open (BLOCKED, queued): ONB6 step 3 toast text reading (desktop PC-22, phone PC-14); CM2-STORM step 6 visual readings (PC-22, PC-14).
- CM2-STORM Studio batch PASS: step 3 (banner), 4 (density 0.25 to 0.45, rate 60 to 120, Acceleration.X 14; no StormWind, `WindSoundId` nil), 5 (end and auto restored), runner step 86.
- Bookkeeping: ONB6 ticked, row removed from `docs/BACKLOG_INDEX.md` (72 rows), CM2-RC8 deps updated; STORM queue entry reduced to step 6.

## 2026-12-02 CM2-BREAKART part (b) Break area wiring (tier S, plan `docs/plans/CM2-BREAKART.md`; code `4d801fb`)
- Done: `StaffNpcWorld.syncBreakArea` clones `Props/BreakCampfire` through `ArtLibrary` when the template has `Embers` (BasePart) and `ArtRoot` attachment `Stool`; yaw turns the Stool attachment toward `Logs[1]` (reviewer rechecked the `atan2` algebra); parts Anchored, CanTouch off, Structure group; `Fire` and `PointLight` via `lightEmbers`; attribute `BreakArt`. A missing or incomplete template falls back to `buildProcedural` (no error path). Playtest step 45 uses the art names when `BreakArt` is true. `docs/MODEL_INTEGRATION.md` section added.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1085/1085 rojo=ok (count unchanged, no headless test touches `StaffNpcWorld`).
- Studio: BLOCKED (owner in a live Play session, no Edit DataModel); nothing ran, nothing is claimed. Smoke, `only={"45"}` and the (b) checks incl. stool orientation queued in "Studio-Test ausstehend". Unverified: the Stool attachment X/Z to Roblox axis mapping.
- Bookkeeping: ticked, row removed from `docs/BACKLOG_INDEX.md` (71 rows).

## 2026-12-02 CM2-NOLAYOUT Remove the Layout action tile (tier M, plan `docs/plans/CM2-NOLAYOUT.md`; code `8956192`)
- Done: no `LayoutTile` and no 1 s loop in `StockingMode.client.lua`; key L keeps the `processed`/focused-textbox guards and starts stocking via `startFromKey` at the lowest own bay with trees. Tutorial Stock points at the bay (world arrow plus trail); `tutorialStockPrompt` ("Press Stock at the bay" / DE) shows within prompt reach. `layoutTile` and `tutorialLayoutTile` keys removed, no dead key.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1087/1087 rojo=ok (plan expects 1087); `ui_scan` 0 hits.
- Studio (Edit mode, Rojo synced, Source byte counts equal): smoke plus `only={"85"}` plus `only={"45"}` 16/16 PASS. Step 2 PASS: no `LayoutTile` and no `LayoutTileTap`; trail target `Bay_1` with `worldArrow`; hint "Walk to the bay"; `probe ""` 0. Step 3 partly PASS: hint switched to "Press Stock at the bay" at 3.2 studs; opening the prompt BLOCKED (MCP key E unreliable, hook `prompt` has no stock kind). Step 4 key L BLOCKED (MCP keyboard). Both queued.
- CM2-BREAKART (b) Studio: step 45 `STAFF_BREAK` PASS: `BreakArt` true, `Embers` with Fire and PointLight, Stool attachment world position equals the `Logs[1]` spot, bench colliders at seats 2 and 3. Open: break-area screenshot (3D world renders black in the capture) and phone look.
- PC-22 note for the planner: the Play viewport read 1564x730 in this run (above 800x500); desktop screenshot `CM2_PC22_bay_hint_3` shows the bay hint. PC-22 not resolved here.
- Bookkeeping: ticked, row removed from `docs/BACKLOG_INDEX.md` (75 rows); queue: NOLAYOUT entry added, UIHALF `LayoutTile` readings, UIREF-HUD (3)/(4) and BREAKART (b) readings removed.

