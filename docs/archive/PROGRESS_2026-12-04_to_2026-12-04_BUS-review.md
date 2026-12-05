## 2026-12-04 CM2-BUS reviewed and committed (reviewer, main; plan `docs/plans/CM2-BUS.md`, tier L, code 394bcbd)
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1519/1519 (1507 + 12; re-run by the reviewer, working tree unchanged since the pre-review). Plan edit (VillageTree excluded from the bus clearance check, step 103 full mode only) committed with the code.
- Rojo plugin disconnected ~night 12-04, files mirrored via MCP: `main.server.lua`, `StudioTestService`, `VehicleWorld`, 6 test cases (CustomerNpcService, CustomerSimulationService, GameConfig, NpcTransactions, TrafficPath, TrafficSim), `Steps/Vehicles.lua` (10 files rewritten; 12 already matched; all 22 `.lua` files equal the repo by length and byte-sum mod 2^31).
- Studio (playtester, mirrored files): smoke `only {37,73,78,101}` 17/17 PASS (101: arrive 16.6 s, min gap 10.15, hz 60.0/60.0, kbps 6.1, off path ok); full `only {103}` 14/14 PASS (alight 43.3 s, sale 49.1 s, board 82.6 s, hz 60.0/60.0, kbps 6.1, art `Art` = uploaded bus model, no fallback; forced passenger alighted and boarded, 2 bus runs, trafficLoad fallbacks 0, left 0).
- Console: UiSkins TimedOut (known), Assistant plugin warning, no `[ChristmasMarket2]` errors.
- Not run: full run on real Rojo sync (queued; CM2-50 must not run on mirrored files), phone frame time with the bus (RC10 live check 8), screenshots (BLOCKED, `screen_capture` renders the world black).
- Backlog: CM2-BUS ticked, index row removed (34 rows); queue entry "CM2-BUS residual" added.

