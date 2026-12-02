## 2026-12-02 CM2-SLIM run 15 (tier S, standing plan with Amendment 1; docs only)
- Before/after (KB): `CLAUDE_BACKLOG.md` 79.9 -> 70.3, `DECISION_LOG.md` 79.3 -> 65.8, `BACKLOG_LATER.md` 33.4 -> 37.4 (appended). Read per task (CLAUDE.md 8.1 + backlog + last 60 KB of the log): 149.4 -> 139.8 KB. Other top files unchanged (UiKit.lua 125 KB, UiTheme_Test.lua 122 KB, UiTheme.lua 87 KB, WorldService.lua 62 KB). Lines: src 51894, tests 41357, docs 14105 (was 14163, archives excluded).
- Moved verbatim (every removed line checked present in the target): PC "Erledigt" block, CM2-RC8 entry and status lines, Studio-queue intro and desktop-batch paragraph to `docs/archive/BACKLOG_DONE_2026-12-02_SLIM15.md`; owner entries 2026-11-28/29 (Go/No-Go, vibe pass, UI v2, Hub listing, Released) to `docs/archive/DECISION_LOG_2026-11-28_to_2026-11-29_owner.md` with a binding pointer section in the log; open entries VIBE4, CM2-49 and CM2-SUPP to `docs/BACKLOG_LATER.md`, stubs keep tier and Depends (match `BACKLOG_INDEX.md`; index 68 = open 68, no row change).
- Finds: no dead files (3 test cases load by folder scan), no Luau file over 800 lines in the loose check (UiKit.lua has 3717 lines, split 25a-25c already filed), dead-code greps not run. Reviewer fix: the implementer's DECISION_LOG and archive files had CRLF line endings (whole-file diff); normalised to LF like the rest.
- Checks: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1121/1121 rojo=ok (count unchanged). Studio: not needed (docs only).

## 2026-12-02 CM2-ADVART Advent calendar visual upgrade (tier M, plan `docs/plans/CM2-ADVART.md` incl. Amendment 1; code `246d783`)
- Change: `advent_backdrop.png` committed (sha256 matches the plan) and cut to `art_advent_backdrop` (1024 x 672, 82 `art_*`); decal uploaded (status 136 ok, 0 pending); `UiTheme` `AdventBoard`, `AdventDoorArt`, `adventDoorState`, `adventBoardLayout`, wreath title icon, Advent `maxWidth` 640; `UiKit.clearCornerArt`; `AdventPanel` board area, door art per state with number plate, special badges, ready pulse, fallbacks to today's look until the art loads (`UiSkins.onReady`).
- Requests: diff vs HEAD leaves the Advent claim path (`Advent.Open {door}`, in-flight guard, error keys) unchanged.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1124/1124 rojo=ok (plan 1124 = 1121 + 3); implementer: `ui_scan` 0, `ui_assets` ok, cut rerun byte-identical.
- Own decisions (implementer): `ART_FILL_RGB` local table, literal 24 and plain boxes in `adventBoardLayout`, outline colour set at creation, default grid alignment (minor details).
- Studio: deferred (batch); desktop readings (incl. no `Skin` child on the art doors) and phones (PC-14) queued in "Studio-Test ausstehend", not run.
- Bookkeeping: ticked, entry archived (`docs/archive/BACKLOG_DONE_2026-12-02_ADVART.md`), index row removed (67 rows), PROGRESS archived (LMSTYLE-b, LMSTYLE-c, RC8FIX1, RC8).

## 2026-12-02 CM2-NET2 Netting machine models (MODEL, art lane, plan `docs/plans/CM2-NET2.md`; model commit see git log)
- Models (original, cm2 kit): `Props/NettingMachineManual` 1068 tris / 5 MP, `Props/NettingMachineElectric` 1640 / 10, `Props/NettingRack` 712 / 4, `Props/TreeNet` 1400 / 2 (rack tier B, others A); attachments and named MeshParts per contract (MODEL_INTEGRATION "Netting machine art"); renders reviewed against the quality reference.
- Evidence: `art.luau verify release.rbxlx` 72 integrated / 0 pending / 0 failed (modeler); reviewer `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1124/1124 rojo=ok (count unchanged, no code references the models).
- Deviations (modeler): electric wall bases + arms, fins as 4 ribs, snow 0.2/0.12, manual handle bar y 1.64, three steel bands, TreeNet diamond faces; TreeNet strands 0.05 studs may read thin (check in the NET1 Studio test).
- Planner Amendment 1 to `CM2-NET1.md` (squeeze + `Props/TreeNet`) committed with it; NET1 code still held until RC8 is published.
- Studio: not run (art only; wiring and look check come with NET1/NET4). Backlog: NET2 stays open for (d), status line added, index row updated.

## 2026-12-02 CM2-RC8 release check on `0d9c006` and end-of-run backlog refresh (planner docs; publish = PC-30)
- Release check on `main` `0d9c006` (tested code; later commits are docs only): Studio `runPlaytest` full `steps=89 pass=89 fail=0 seconds=1106`, soak `steps=8 pass=8 fail=0 seconds=683`, Rojo synced; `lune run tools/check.luau` 1124/1124; `art.luau verify` 72 integrated / 0 pending / 0 failed.
- Skins: 136/136 failed at first; the background retry reached `ready=136 complete=true round=9` (CM2-SKINRETRY works, queue entry removed).
- Warnings seen (no failure): MissingArtAsset `Trees/FrostcrownFir/Small`, asset 203785492 x6, DataStore request queue.
- Docs: new PC-30 (restart Studio, publish RC8, live checks) in `docs/CLAUDE_BACKLOG.md`; NET1 and RC9 depend on PC-30; `docs/RELEASE_CHECKLIST.md` B6b updated; `docs/BACKLOG_INDEX.md` rebuilt (67 rows = 67 open `[ ] **`; backlog 75 KB).
- RC8 is not published yet; the publish is the owner's step (PC-30).

