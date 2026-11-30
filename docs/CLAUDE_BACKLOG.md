# Claude Code — development backlog
Updated: 2026-11-30 (planner: owner decision "kid-simple UI", launch item 0f with CM2-KID1..3 at the top of the launch order, after the CM2-ONB1 commit). Before: 2026-11-29 (planner, CM2-BLIDX: pick index `docs/BACKLOG_INDEX.md` added; done text and far-off full entries moved to `docs/archive/BACKLOG_DONE_2026-11-29.md` "Archived by CM2-BLIDX"; the owner pulled CM2-BLIDX and CM2-CHECK forward to 2026-11-29, ahead of the CM2-ONB1 commit). Older done text: `docs/archive/BACKLOG_*.md`.
**hasseln picks from `docs/BACKLOG_INDEX.md`** and then reads only the chosen task's entry here (`grep -n "<ID>" docs/CLAUDE_BACKLOG.md`). Index rule: "How to work".
Für dich am PC: **next: the CM2-ONB1 Studio test and commit (its code is in the working tree), then your top priority, launch item 0f "kid-simple UI" (CM2-KID1 start flow → KID2 HUD → KID3 panels and text), then the rest of 0e (ONB2 …); what of 0f, ONB1, ONB2, ONB3, ONB3B and ONB6 is done by Thu 2026-12-03 goes into release candidate CM2-RC8, which you publish from the one Studio place before your ad campaign (Fri 2026-12-04 21:00 CET to Sun 2026-12-06 21:00 CET).** Your Hub steps (`docs/RELEASE_CHECKLIST.md` B7): delete the API key "CM2 Place Publish"; archive the accidental private duplicate (universe 10779671861, optional); set devices (B5.5); under-16 access (1,000-Robux fee) is your decision. Next releases: B6b, from the one Studio place (fresh `rojo serve default.project.json`, checks, Publish to Roblox); then CM2-LOC13.
Status: **launched, public (16+) since 2026-11-29**: live version 320 = RC7 `8033c74` (place 92354134900807, universe 10777859950; DECISION_LOG 2026-11-29 "Released"); the duplicate universe 10779671861 is private. Every task lands on `main` as an update the owner publishes per RELEASE_CHECKLIST B6b. Binding order = "Launch order"; pick order = the index.
- Open in Gate A: only line 14 (phone time: PC-12 → CM2-49T). Open PC entries: PC-12, PC-14, PC-15 (launch item 1), PC-1 (Gate C).
- Done except phone or locale readings (not ticked): 18a, 18a1, 19, 20, 22 (ticked by 18a4 CM2-SUPP, needs PC-14); 22a3 (by 22a3d CM2-UI3H, needs PC-15); 22a and CM2-VIBE4 (by 22a4 CM2-UIP).
- **Release process (owner 2026-11-29):** exactly one Studio experience (place 92354134900807); the owner publishes it after the B6b checks; no release files, no `release.project.json` publish, no worktrees. Test code from `default.project.json` is inert live (code reading, DECISION_LOG 2026-11-29). While the owner runs B6b, agents leave the working tree alone (no checkout, reset or stash).
- **Next run** (owner 2026-11-30, kid-simple UI first): ONB1 (Studio test, commit) → CM2-KID1 → CM2-KID2 → CM2-KID3 → ONB2 → ONB3 → ONB3B → ONB6 → CM2-RC8 (before the ad) → ONB4 → ONB5 → ONB7; then item 1 as the PC entries resolve (CM2-49T → 18a4 CM2-SUPP → 22a3d CM2-UI3H → 22a4 CM2-UIP); then Gate C from CM2-G18. A task whose PC entry is open is skipped that run.
- Owner decisions in force: reduced launch scope per Go/No-Go (2026-11-28); no Swarve pack in the game, it stays an optional template add-on 22b (2026-11-26); FPS measurements and captures gate no tick (2026-11-25).
- Hygiene: last CM2-SLIM run 7 (inside CM2-CLEAN1, 8dad3fa, 2026-11-29). DECISION_LOG over 60 KB. GitHub issues stay open until the owner closes them.

## Für den Owner am PC
Blockers only the owner can resolve (Studio, Rojo plugin, access, tools, decisions). The `planner` writes them during `hasseln` in the format of `.claude/skills/hasseln/SKILL.md`; the next run checks each `Prüfen` first, then starts its `Danach` task.

### PC-12 Tutorial auf dem Telefon selbst spielen und die Zeit stoppen (CM2-49, Zeile 14)
- Status: offen
- Art: studio
- Problem: Gate A hängt nur noch an der Spielerzeit von Zeile 14 („ein neuer Spielstand schafft das Tutorial auf dem Telefon-Simulator in unter 3 Minuten“), die nur ein Mensch messen kann (alle Funktionsschritte PASS, der Agent-Lauf brauchte 341 s inklusive Werkzeug-Wartezeit). In der Go/No-Go-Zusammenfassung (CM2-50a) als „out“ geführt; die Zeit schließt Gate A nachträglich.
- Deine Schritte:
  1. Roblox Studio mit dem Projekt-Place öffnen, Rojo verbinden (Port 34872), `main` aktuell.
  2. Test → Device: „iPhone 7“ (oder ein anderes Telefon) wählen, dann Play.
  3. Im Spielstand-Menü einen neuen Spielstand anlegen (Solo); in dem Moment eine Stoppuhr starten.
  4. Das Tutorial den Hinweisen nach spielen: Bäume bestellen, sie nach der Lieferung aufstellen, den ersten Kunden an der Kasse bedienen. Stoppen, wenn der Hinweis verschwindet (Tutorial fertig).
  5. Im Chat schreiben: „PC-12: <Minuten:Sekunden>“ (z. B. „PC-12: 2:40“), dazu, falls etwas hakte, einen Satz. Den Test-Spielstand danach löschen.
- Prüfen: der Owner hat im Chat „PC-12: <Zeit>“ geschrieben, oder PROGRESS.md enthält die Owner-Zeit für Zeile 14.
- Blockiert: 14 CM2-49 (über CM2-49T)
- Danach: CM2-49T (erste Aufgabe des nächsten Laufs; docs only, braucht kein Studio)
- WIP-Branch: none
- Seit: 2026-11-26, hasseln

### PC-14 Telefon-Gerät und deutsche Sprache im Studio-Emulator wählen (CM2-SUPP, CM2-UIP)
- Status: offen
- Art: studio
- Problem: Das Roblox-Studio-MCP kann weder den Geräte-Emulator noch die Test-Sprache umstellen; deshalb sind die Telefon-Ablesungen bei 666x374 (Lieferanten-Panel, Adventskalender, Event-Shop, Namensschild, „#n“-Schild) und die Ablesung mit deutscher Roblox-Sprache (CM2-43) BLOCKED, und 18a, 18a1, 19, 20 und 22 bleiben offen. Knöpfe drücken kann der Playtester seit CM2-UI1 selbst (Studio-only `StudioUiHook`); vom Owner braucht es nur die Emulator-Einstellungen. In der Go/No-Go-Zusammenfassung (CM2-50a) als „out“ geführt.
- Deine Schritte:
  1. Roblox Studio mit dem Projekt-Place öffnen, Rojo verbinden (Port 34872), `main` aktuell.
  2. Test → Device: ein Telefon mit etwa 666x374 wählen (z. B. „iPhone 7“ quer oder ein eigenes Gerät 666x374).
  3. Test → Player (Player Emulator): „Enable Test Profile“ an, Locale „Deutsch (de-de)“ wählen.
  4. Studio maximiert und sichtbar lassen (nicht minimieren, kein anderes Fenster darüber), dann im Chat schreiben: „PC-14 erledigt“ und welches Gerät gewählt ist.
  5. Später im selben Lauf, wenn der Chat „CM2-UIP Tablet“ meldet: Test → Device auf ein Tablet (z. B. „iPad“) umstellen. Bist du dann nicht am PC, wird nur der Tablet-Teil BLOCKED und kommt in einen neuen PC-Eintrag.
- Prüfen: der Playtester liest in Play die Client-`workspace.CurrentCamera.ViewportSize` ≈ 666x374 (oder die Größe des gewählten Telefons) und `LocalizationService.RobloxLocaleId` beginnt mit „de“, und schreibt beides in PROGRESS.md.
- Blockiert: 18a4 CM2-SUPP (und darüber die Haken von 18a, 18a1, 19, 20, 22), 22a4 CM2-UIP (und darüber die Haken von 22a3 und 22a)
- Danach: 18a4 CM2-SUPP (direkt nach CM2-49T; nur Messwerte); 22a4 CM2-UIP direkt nach 22a3d CM2-UI3H
- WIP-Branch: none
- Seit: 2026-11-27, hasseln

### PC-15 Entscheidung: wie das HUD auf dem Telefon unter 20 % der Fläche kommt (CM2-UI3H)
- Status: offen
- Art: entscheidung
- Problem: PRODUCT_SPEC „Compact on phone“ verlangt, dass die HUD-Kästen (Leiste rechts, Geldanzeige, Einräum-Leiste, Hinweis-Leiste) zusammen höchstens 20 % des Bildschirms belegen. Mit der heutigen Anordnung (Messung CM2-UI3, Baseline in `UiTheme_Test`) geht das auf dem Telefon nur mit einer Verhaltensänderung oder einer anderen Zählweise; das ist keine rein technische Wahl. In der Go/No-Go-Zusammenfassung (CM2-50a) als „out“ geführt.
- Deine Schritte:
  1. Eine Option wählen:
     - (1) Telefon: die Leiste rechts verschwindet hinter einem „Menü“-Knopf; Leiste und Chips werden im Einräum-Modus ausgeblendet. Ändert Verhalten und Tutorial-Hinweise, braucht einen neuen Text-Schlüssel oder ein Symbol.
     - (2) Nur die HUD-Kästen zählen, die außerhalb von Tutorial und Einräum-Modus sichtbar sind (Einräum- und Hinweis-Leiste sind vorübergehend). Kein Verhaltenswechsel.
     - (3) Die Grenze anheben (z. B. auf 30 %).
  2. Empfehlung des Planners: (2), weil sie vor dem Launch nichts am Spielablauf oder Tutorial ändert; zeigt CM2-UI3H, dass die übrigen Kästen trotzdem über 20 % liegen, kommt nur die Leiste aus (1) dazu und der Planner fragt neu.
  3. Im Chat schreiben: „PC-15: <1|2|3>“ (bei 3 mit der neuen Grenze).
- Prüfen: DECISION_LOG.md enthält einen Eintrag mit der Wahl des Owners zu PC-15, oder der Owner hat im Chat „PC-15: <1|2|3>“ geschrieben.
- Blockiert: 22a3d CM2-UI3H (und darüber die Haken von 22a3, 22a4 CM2-UIP und 22a)
- Danach: 22a3d CM2-UI3H (direkt nach 18a4 CM2-SUPP; ändert `src`, kommt als Update nach dem Start), dann 22a4 CM2-UIP
- WIP-Branch: none
- Seit: 2026-11-28, hasseln

### PC-1 Screenshots vom Referenzspiel für den Modell-Look
- Status: offen
- Art: sonstiges
- Problem: Für den Look-Vergleich der fertig modellierten Art (CM2-ARTREF) fehlen Screenshots vom Referenzspiel im Projekt; im Repo liegen nur Textbeschreibungen.
- Deine Schritte:
  1. Lege Screenshots vom Referenzspiel in den Ordner `docs/references/roblox-game/` im Projekt: Verkaufsstand bzw. HQ-Stufen, Lieferwagen, Kundenautos, Abladeplätze, Bäume, Zaun, Map. Mehrere Winkel sind gut.
  2. Alternativ: die 32 Screenshots aus `roblox_codex_blueprint.zip` dorthin entpacken (`docs/archive/REFERENCE_IMAGE_HANDOFF.md`).
  3. Nicht committen; der Ordner bleibt lokal (öffentliches Repo).
- Prüfen: `docs/references/roblox-game/` enthält mindestens 5 Bilddateien.
- Blockiert: CM2-ARTREF
- Danach: CM2-ARTREF (nicht launch-kritisch: Gate C, 4. Aufgabe nach CM2-G18, CM2-13D, CM2-44; CM2-BLIDX und CM2-CHECK zog der Owner am 2026-11-29 in Punkt 0e vor). Alle 41 Modelle sind schon importiert (N5); eine Abweichung, die ARTREF findet, wird eine MODEL-Nacharbeit mit erneutem Upload (Planner 2026-11-24).
- WIP-Branch: none
- Seit: 2026-11-22, hasseln (Owner-Gespräch)

#### Erledigt

- PC-17 Figma- und Adobe-Connector, erledigt (obsolet) 2026-11-28: Owner (via Basechat) will nichts KI-artiges; Firefly entfällt; Figma kommt über UI v2 zurück (DECISION_LOG "owner: UI v2 from Figma, static skins uploaded"), die UI-Neugestaltung CM2-VIBE4 baut die Basechat-Session ohne Connector-Aufgabe für den Owner. Blockiert nichts mehr.
- PC-16 Go/No-Go, erledigt 2026-11-28: Owner „morgen“ = Start 2026-11-29, reduzierter Umfang (DECISION_LOG 2026-11-28; Volltext `docs/archive/BACKLOG_DONE_2026-11-28.md`). Veröffentlicht 2026-11-29 (RC7 `8033c74`, Version 320, öffentlich ab 16); künftige Releases nach `docs/RELEASE_CHECKLIST.md` B6b aus der einen Studio-Experience.
- PC-13 Studio-Fenster sichtbar halten (Client-Viewport 1x1, CM2-SUP), erledigt 2026-11-27: Client-`ViewportSize` 1564x730 (Studio e36ff47a); `LotManagerButton` 142x44 nach Save.Play (CM2-SUPC (a)). Danach lief CM2-SUPC.
- PC-10 (2026-11-26); PC-9 (gestrichen), PC-11, PC-8, PC-4, PC-2, PC-7, PC-6, PC-3, PC-5 erledigt 2026-11-22 bis 2026-11-25. Texte: `docs/archive/BACKLOG_DONE_2026-11-25_to_2026-11-26.md` und ältere Archive.

## Studio-Test ausstehend
Queue of tasks whose Studio playtest is deferred to the next batch run (skill `cm2-task`, step 3). The reviewer adds entries and removes each one after its batch steps pass. Every open reading below is an Accept item of 18a4 CM2-SUPP, 22a4 CM2-UIP; the desktop readings of all entries passed 2026-11-27 (PROGRESS "CM2-SUPC", "CM2-43", "CM2-UI1").

- **CM2-CLEAN2** (plan `docs/plans/CM2-CLEAN2.md`; 0e, ticked): open: Studio smoke run PASS, and no `UiKit`/`UiTheme` error in the client output with the Lot Manager (Employees tab) and HUD open.
- **CM2-VIBE1** (plan `docs/plans/CM2-VIBE1.md`; 0d, ticked): Studio 2026-11-28 (live `rojo serve`): base values blend correctly (day Ambient 90,95,110, OutdoorAmbient 150,145,140, Exposure -0.15; night 60,70,100, 70,80,110, 0.35; step 61 NightLights on at night); NOT applied there: the Lighting children CM2Atmosphere, CM2ColorCorrection, CM2Bloom, CM2SunRays and Brightness 2.2 (DayNight warns "Lighting.CM2... missing"), while `rojo build default.project.json` contains them (known rojo-serve caveat; the release build carries them). Open in CM2-RC5, in a place built with `rojo build` (or after restarting `rojo serve` and reconnecting): measured client Lighting at ClockTime 14 and 22 (values equal the Day and Night tables), `NightLight` on at night, `SnowEmitter.Snow.Rate` 60, step 61 PASS, `probe` 0; `Technology` = Future (if a `rojo serve` session shows another value, record "serve does not apply Technology" and read the built place); quality 1-3 BLOCKED (MCP cannot set quality).
- **CM2-RC4 residual** (RC `a8c8ef3`; SNOW, ORD and SLIM9 passed their desktop steps 2026-11-28): untested: snow quality 1-3 stopping the snow (MCP cannot set quality), ORD save switch clearing the rows, phone looks and readings of snow, hide HUD and recent orders -> UIP.
- **CM2-MUSIC** (plan `docs/plans/CM2-MUSIC.md`; 0b, ticked): open: phone panel check, device emulation 667x317 and 666x374, `probe "MusicUI"` 0 problems and Mute button width >= MinTouch -> UIP (no emulation in the MCP run 2026-11-28).
- **CM2-UICLIP** (plan `docs/plans/CM2-UICLIP.md`; 0b, ticked): open: desktop `probe` 0 problems on PlotPicker (no hook route found; add one or open it through the teleport flow). Advent (problems 0, checked 27) and Event shop (problems 0, checked 16) passed in the CM2-RC3 run 2026-11-28; all other windows passed 2026-11-28.
- **CM2-SUP** (plan `docs/plans/CM2-SUP.md`; 18a): open: phone 666x374 readings → SUPP (b).
- **CM2-TUTHOOK** (18a2, ticked): open: the tutorial target moves `AddRecommended` → `OrderTrees` after `resetTutorial` (in the CM2-UI1 run `AddRecommended` left the cart at "0 trees" on the used save "Playtest A") → SUPP (c), on a fresh save.
- **CM2-A1** (plan `docs/plans/CM2-A1.md`; 19): open: phone readings → SUPP (d).
- **CM2-45** (plan `docs/plans/CM2-45.md`; 20): open: phone readings → SUPP (e).
- **CM2-GATEW** (plan `docs/archive/plans/CM2-GATEW.md`, ticked): open: the name board readable from the road at phone size → SUPP (f).
- **CM2-14W** (plan `docs/archive/plans/CM2-14W.md`, ticked): open: 6-plot facing and the `#n` label at phone size → SUPP (f). The roof tree FAIL is resolved by CM2-14WR (2026-11-28).
- **CM2-VIBE5 B1, B2, B3** (plan `docs/plans/CM2-VIBE5.md`; forest firs, clusters, VillageTree; 12 sale trees Trees/{DouglasFir,FrasierFir,NobleFir,BlueSpruce}/{Small,Medium,Large}; 2 specials Trees/{FrostcrownFir,HollyberrySpruce}/Large): open: in RC5, step 56 (overlaps 0, counts unchanged) and step 21 ("67 blender models ... 0 failed", no `[ART]` warning for the 4) with the new art; screenshot from the road: green firs with white tips, no gap between tiers. B2 adds the step 64 TREE_ART check (12 sale trees: models present, size within +-10 %, collider and `TreeBase` attachment intact, planted tree reads green with white tips from the plot); B3 adds the 2 specials to step 64 TREE_ART (14 trees in all).
- **CM2-43** (no plan; 22): open: a German Roblox locale reads English, the "+ N more" cart line → SUPP (h).
- **CM2-UI1** (plan `docs/archive/plans/CM2-UI1.md`; 22a1, ticked): open: phone and tablet → UIP. (PlotPicker over Finder dim passed 2026-11-28 via CM2-UI2 step 4.)
- **CM2-UI3M** (plan `docs/plans/CM2-UI3M.md`; 22a3c, ticked): desktop H4b 0 on all 6 tabs passed 2026-11-28; open: phone readings of the Lot Manager → UIP.
- **CM2-UI3D** (plan `docs/archive/plans/CM2-UI3D.md`; 22a3b, ticked): Advent and Event desktop windows passed 2026-11-28 (CM2-UI3M run); open: phone readings and the overlap rule (no H4b probe in the runner) → UIP.
- **CM2-RAILSKIN** (plan `docs/plans/CM2-RAILSKIN.md`; ticked): still open after the RC6 full run (not run in Studio; known open check, not a blocker): label fit of the Advent and Event rail buttons (hidden in the 2026-11-28 session: AdventPhase=Before, no event); 1024x710 and phones 667x317, 666x374 with `probe "HudRailUI"` 0 and no clipped label -> UIP (CM2-UIP).
- **CM2-UIPOLISH** (plan `docs/plans/CM2-UIPOLISH.md`; ticked): still open after the RC6 full run (not a blocker; the crash path itself passed in RC6: `DailyClaimable=true` gave MiniDaily "Ready to claim", no nil call, no ModalCoordinator warning; the card stayed hidden because the save picker was open, so close-while-due was not seen): with `DailyClaimable` or the advent card due, open and close a window and check `MiniDaily` / `MiniAdvent` stay visible and no "attempt to call a nil value"; Closed and Paused pill (Muted and Gold fill, OpenDot hidden); 1024x710 and phones 667x317, 666x374 with `probe ""` 0 and rail cap x = tile x on phones -> UIP. Console note: "MemoryStoreService InternalError HashMap.Update CM2_SaveServers_v1_Studio" x3 in Studio is MemoryStore noise.

## How to work
- Pick the next task from `docs/BACKLOG_INDEX.md` (column `#` = pick order) and read only its entry here (grep by ID). Work in dependency order ("Rules for the order"); a task ends with implementation, tests, a PROGRESS entry, the commit SHA and reviewer evidence, never on code generation alone.
- **Index rule (CM2-BLIDX):** every agent that ticks a task, files one, or changes its status, depends or PC entry updates the task's row in `docs/BACKLOG_INDEX.md` in the same commit (a ticked task's row is removed, the rows after it are renumbered); a change to "Studio-Test ausstehend" also updates the index queue line. The reviewer checks it before committing. Each open task has exactly one open-checkbox entry here and one index row.
- CM2-01..CM2-50 are **planning IDs**; `(#n)` is the GitHub issue `https://github.com/Valentindghjg/Christmas-market2/issues/n` (CM2-01..19 → #1–#19, CM2-20..50 → #21–#51; the P0–P5 mapping: `docs/archive/BACKLOG_DONE_2026-11-29.md`). The owner closes an issue when the line that covers it is done. Publication and paid actions require explicit owner approval.
- Old follow-up IDs (2026-11-21 review) and the lines that cover them: CM2-R2 → closes with CM2-44; R4 → 32; G8 → 26; G9 → 27a, 27b; G13 → 27; G17 → 36; G18 → 21.
- **Repo hygiene:** `.claude/settings.local.json` exists, is not git-ignored and must never be committed; stage files by name, never `git add -A` or `git add .`.

## Recurring task: CM2-SLIM repo hygiene (owner decision 2026-11-24)
One `cm2-task` per run, ID `CM2-SLIM` plus its date. **Tier S**: no planner; `implementer` (Sonnet medium) works from the plan below; `reviewer` puts `(CM2-SLIM)` in every commit subject (the due check finds the last run by it). Old wording of this section: archive (CM2-SLIM4).

**Due** (hasseln step 2 checks it before picking a task; by hand: `cm2-task CM2-SLIM`) when any holds: no commit subject has `CM2-SLIM` yet; 8 or more `feat`/`fix` commits since the last one (`git log --oneline <last SLIM sha>..HEAD | grep -cE "^[0-9a-f]+ (feat|fix)"`); `docs/CLAUDE_BACKLOG.md` or `docs/DECISION_LOG.md` over 80 KB, or `CLAUDE.md` over 16 KB; the next task is CM2-47 (QA) or CM2-48 (release candidate); or the open tasks and the index rows differ in number (`grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md` vs `grep -cE '^\| [0-9]+ \|' docs/BACKLOG_INDEX.md`; that run rebuilds the index rows from the backlog entries).

**Plan:** Goal, Method, Find, Fix, File-do-not-fix and Accept stand unchanged in the standing plan `docs/plans/CM2-SLIM.md` (tier S; moved by CM2-SLIM4b); each run passes that path to `implementer`.

Runs: 2026-11-25 (first run); 2026-11-26 (run 2, 5c3a7ef, 8c08663); 2026-11-27 (run 3, a3c0ba5, 919bb1e); 2026-11-28 (run 4, 88c5151, 701cc4c); 2026-11-28 (run 5, be07834, 9e6686e, e219f3e); 2026-11-28 (run 6, f6e2bfc, dff3698, 96b831d); 2026-11-29 (run 7, inside CM2-CLEAN1). Follow-ups CM2-SLIM1..10 and SLIM4b are done (archives); the splits 25a–25c come after launch.

## Launch order
Binding work order since 2026-11-21 (DECISION_LOG "Launch order"); its top is the "1st Advent launch list" (owner 2026-11-27) with launch item 0f (owner 2026-11-30, highest priority) and 0e (owner 2026-11-29). Pick order and status per task: `docs/BACKLOG_INDEX.md`.

### Rules for the order
- Work top to bottom. A task is **ready** when every dependency is done (reviewer COMMITTED). If the next task is blocked, take the next ready one and record the blocker on the blocked line.
- Every task runs through `cm2-task`. The tier on the task's line picks the planner (owner decision 2026-11-24): S runs without a plan, so its entry needs a goal and verifiable acceptance criteria; M and MODEL go to `planner` (Opus medium), L to `planner-high` (Opus high). The planner can still raise the tier in the plan.
- **MODEL tasks** use `docs/art/quality-reference/`; the planner sets the quality tier (A or B) per model. Feature tasks never wait for art.
- Every task ends with the standard checks (`stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau`, `rojo build`) plus its own criteria below. A Studio criterion is PASS only if the `playtester` ran it; otherwise it is BLOCKED and the task stays open for that item.
- No publication, no creation or activation of Robux products by engineering (PRODUCT_SPEC). Product, gamepass and group IDs come from the owner through config.
- **UI stays functional until CM2-UI** (owner decision 2026-11-22, PRODUCT_SPEC "UI look"; CM2-UI itself builds its own style on `UiTheme`/`UiKit` without any UI pack, owner 2026-11-26). Every UI before order 22a uses only `UiTheme` tokens and `UiKit` builders, with no hard-coded colours, fonts or sizes, no image assets and no visual polish. A plan that wants more is out of scope until CM2-UI. Screens built after CM2-UI use its style.

### Launch gates
| Gate | Target date | Content |
|---|---|---|
| **A — Friends test ready** | 2026-11-26 | Order 1–15: core loop, staff, saves with Duo/Trio/Quad and invite code, Robux shop wired, tutorial, touch UI. Open: line 14 (PC-12). |
| **B — Go/No-Go build** | 2026-11-28 (done; launched 2026-11-29) | The 1st Advent launch list; open only the readings item 1 ticks. |
| **C — 2nd Advent at the latest** | 2026-12-06 | Deferred launch items 21 CM2-G18, CM2-13D, CM2-44, CM2-ARTREF; then order 26–31; plus any launch-list item cut on 2026-11-28. |
| **After launch** | — | 25a–25c CM2-SPLIT-a/b/c, 22b CM2-UI-TPL, order 32–37d, then Version 2. |

### 1st Advent launch list (owner 2026-11-27)
Binding (a PC entry's "Danach" pointing here means this list). hasseln step 1 checks each PC `Prüfen` field; a task whose PC entry is open is skipped for that run. If Rojo drops again, the planner reopens PC-11 and Studio criteria go to "Studio-Test ausstehend" (code work goes on). Done: 0 (Go/No-Go, released 2026-11-29), 0a–0c (RCs `ce265b6`, `f181bb9`, `a8c8ef3`), 0d (vibe pass through RC5, RC6, RC7), 23–25, CM2-CLEAN1, CLEAN2, BLIDX (text: `docs/archive/BACKLOG_DONE_2026-11-28.md`, `docs/archive/BACKLOG_DONE_2026-11-29.md`).
0f. **Kid-simple UI** (owner 2026-11-30, highest priority; ahead of every open item below, incl. the vibe tasks and ONB2+): **CM2-ONB1** finishes first only because its code is already in the working tree (Studio test and commit) → **CM2-KID1** → **CM2-KID2** → **CM2-KID3** → then the rest of 0e from ONB2. What of 0f is done by Thu 2026-12-03 goes into CM2-RC8.
0e. **Cleanup, then first-session onboarding** (owner 2026-11-29; after 0f, ahead of every other open item below): CLEAN1 (done) → CLEAN2 (done) → **CM2-BLIDX** (done) and **CM2-CHECK** (both pulled forward by the owner 2026-11-29, ahead of the ONB1 commit) → **CM2-ONB1** → ONB2 → ONB3 → ONB3B → ONB6 → **CM2-RC8** (target: live before the ad campaign, Fri 2026-12-04 21:00 CET) → ONB4 → ONB5 → ONB7. What misses the RC8 date ships in a later update.
1. **PC follow-ups** (as PC-12, PC-14, PC-15 resolve): **CM2-49T** (Danach of PC-12) → 18a4 **CM2-SUPP** (Danach of PC-14; ticks 18a, 18a1, 19, 20, 22) → 22a3d **CM2-UI3H** (Danach of PC-15; ticks 22a3) → 22a4 **CM2-UIP** (needs PC-14; ticks 22a and CM2-VIBE4) → any M fix task filed for a FAIL in these tasks (placed right after the failing line). The friends test (line 15) stays optional.
2. Then **Gate C** (N6), from 21 CM2-G18.
- **Cut line (applied):** CM2-50a listed CM2-49T, CM2-SUPP, CM2-UI3H and CM2-UIP as "out of 1st Advent launch"; they come as post-launch updates. RC8 cut: what is not done by Thu 2026-12-03 ships after the ad.

**Launch item 0f: kid-simple UI (owner 2026-11-30, PRODUCT_SPEC top bullet "Kid-simple UI", DECISION_LOG "kid-simple UI")**: order above. Rules 1–7 (pictures before words; label ≤ 3 words, hint ≤ 6, error ≤ 8; one thing at a time; start in ≤ 2 taps; HUD cash + day/time + one goal, the rest behind "More"; tree rows picture + price + −/+; toasts ≤ 5 words; en + de keys with a text-length check) are in the PRODUCT_SPEC bullet. Rules for all KID tasks: server authority unchanged; player text only through `Localization.lua` keys, shortened in place; UI through `UiTheme`/`UiKit` in the VIBE4 style with our own code-drawn icons; no feature removed, only moved behind a tap; Studio at once (KID1 touches saves and world wiring; KID2 and KID3 are the visible launch change); every Accept includes Studio screenshots or UI readings at desktop and phone size, the UI probe (`probe`/ui_scan) 0 and `lune run tools/check.luau` PASS. The planner may raise a tier or split a task.
- [ ] **CM2-KID1 Start in two taps** (rule 3) · L (plan; save-slot creation, plot claim, join flow) · Depends: ONB1. Goal: a first-time player plays after at most 2 taps. Accept:
    - (a) A player with no save gets a solo save created on the server (default name from a string key, no naming, no size or code screen) and sees the free lots highlighted; one tap on a lot claims it; with no tap, the nearest free lot is claimed after `GameConfig` seconds the plan sets (PROVISIONAL 8); the claim reuses today's server validation and session lock.
    - (b) A returning player resumes the last-played save without a picker; the save list, renaming, co-op sizes (Duo/Trio/Quad) and invite codes stay reachable behind one "Saves" button; "Join friend" is one big separate button with a number pad for the code.
    - (c) Teleport joins ("Being played by X – Join"), teammate joins to their plot, "server full" and the session lock keep working; a save is never created twice for one player (idempotent across rejoin and a double tap).
    - (d) Headless tests for auto-create once, auto-resume and the auto-claim fallback; Studio: fresh player join → playing in ≤ 2 taps, returning player, invite-code join and teleport join PASS; desktop and phone screenshots.
- [ ] **CM2-KID2 HUD, rail and status sign declutter** (rules 1, 2, 4) · M (plan; client UI only) · Depends: KID1. Goal: the screen shows only what matters now. Accept:
    - (a) Default HUD: cash, day/time and one next-goal slot (today's tutorial or quest line, the slot ONB4's goal card takes later); nothing else visible by default.
    - (b) Secondary rail buttons (saves, team, find players, music, hide HUD and any other non-core button the plan lists) fold into one "More" button; each stays reachable in ≤ 2 taps.
    - (c) The status sign shows company, cash and day; details on tap.
    - (d) Every visible HUD label ≤ 3 words, hints ≤ 6; Studio desktop and phone screenshots, HUD within the phone area rule of CM2-UI3H where it already holds.
- [ ] **CM2-KID3 Panels and text diet** (rules 1, 2, 5, 6, 7) · M (plan; client UI and strings; the planner splits it if it exceeds the M plan budget) · Depends: KID2. Goal: every panel reads at a glance. Accept:
    - (a) Lot Manager, supplier and tree rows: tree picture + one price for the chosen size + big −/+; size as S/M/L picture tabs; demand as a coloured arrow icon (no "HIGH DEMAND" text); stock, refresh and sell-back details only on tap ("i").
    - (b) Quests, shop, toasts, tutorial steps and errors shortened: tutorial and toasts ≤ 5 words plus the arrow/trail, errors ≤ 8 words with an icon; no paragraph visible in normal play.
    - (c) All changed text through `Localization.lua` keys, en and de shortened in place; a new headless text-length check enforces label ≤ 3, hint ≤ 6, error ≤ 8 words for HUD and panel keys with a short allow-list (error and legal text) and fails the check run on a violation.
    - (d) Studio screenshots of each changed panel at desktop and phone size; server behaviour (prices, orders, purchases) unchanged, the existing tests PASS.

**Launch item 0e: cleanup, then first-session onboarding (owner 2026-11-29, DECISION_LOG "repo cleanup first, then first-session onboarding overhaul")**: order above. Ad campaign (owner, booked): Fri 2026-12-04 21:00 CET to Sun 2026-12-06 21:00 CET; ONB1, ONB2, ONB3, ONB3B and ONB6 aim to be in RC8 before it. Rules for all ONB tasks: server authority; rewards and grants idempotent and once per save or player; player text only through `Localization.lua` keys; UI through `UiTheme`/`UiKit` in the VIBE4 style; Studio per `cm2-task` (every ONB task touches saves, money, rewards or world wiring, so Studio runs at once); standard checks. The planner may raise a tier.
- [x] **CM2-CLEAN1 Repo cleanup**, done 2026-11-29 (62705d6, 2e31c8c, 8dad3fa), see archive `docs/archive/BACKLOG_DONE_2026-11-29.md`
- [x] **CM2-CLEAN2 Dead code and stale config sweep**, done 2026-11-29 (ef55fb0; Studio smoke queued), see archive
- [x] **CM2-BLIDX Backlog index for hasseln**, done 2026-11-29 (`docs/BACKLOG_INDEX.md`; rules in hasseln step 2, `cm2-task` step 4 and the CM2-SLIM due rules; the template repo the same), see archive. Follow-up note (reviewer 2026-11-29): the backlog is 56 KB, not the 40 KB target of (b); the next cut is moving "Studio-Test ausstehend" into its own file (a workflow decision for the planner, not done here)
- [x] **CM2-CHECK One check command with a one-line result**, done 2026-11-29 (`tools/check.luau`, `tools/lib/CheckSummary.luau`, headless test `tests/tools/check.luau`; implementer rule 5, reviewer rule 4 and `docs/plans/TEMPLATE.md` "Acceptance" name it; the template repo the same), see archive
- [ ] **CM2-ONB1 Onboarding funnel analytics** (idea 13) · M (plan) · Depends: CLEAN2. Goal: the ad window produces funnel data. Accept:
    - (a) The server calls Roblox `AnalyticsService:LogOnboardingFunnelStepEvent` once per player for each step, in order: joined, save chosen, plot chosen, character at lot, each tutorial step (today's `src/shared/Tutorial.lua` steps; ONB3 renames them and keeps the numbering contiguous), first sale, tutorial done; plus `LogFunnelStepEvent` for the first-session milestones the plan names (first order, first unlock).
    - (b) All calls in one server module (the plan picks extending `src/server/Services/AnalyticsService.lua` or a new one), wrapped in `pcall`, server only; step numbers and names in one config table; a step never fires twice for one player in a session.
    - (c) Headless test of the step table and the once guard; Studio: the steps fire in order on a fresh save (seen in the Studio output).
    - *Status 2026-11-29: implemented (plan `docs/plans/CM2-ONB1.md`), uncommitted in the working tree; review and commit are next.*
- [ ] **CM2-ONB2 Aerial camera from join, spawn at the own lot** (owner idea, idea 5) · M (plan; L if the plan changes plot claim or session lock code) · Depends: KID3 (0f first, owner 2026-11-30). Kid-simple: after KID1 a first-time player sees the highlighted-lot tap over the aerial view instead of the SavePicker; ONB2 keeps only the camera and spawn part. Goal: the player hovers over the village until save and plot are chosen, then appears at the own lot facing it. Accept:
    - (a) From join until the plot is set the client camera is a scripted aerial view over the village, with SavePicker and PlotPicker shown over it; no character stands on the ground meanwhile.
    - (b) Once the plot is set (own pick or a teammate's plot) the character spawns at the lot entrance facing the lot and the camera eases from the aerial view to the player; respawn also lands at the own lot.
    - (c) Teleport joins ("Being played by X – Join") and "server full" keep working; Studio: fresh join, teammate join and respawn PASS; both pickers readable over the aerial view on a phone size.
- [ ] **CM2-ONB3 Hands-on first session** (ideas 1, 2) · L (plan; save state, inventory, delivery) · Depends: ONB2. Goal: the first minutes are doing, not waiting. Accept:
    - (a) A new save's first session starts with starter trees in the bay (count and species in `GameConfig`, set by the plan), granted once per save on the server, idempotent across rejoin and teammates.
    - (b) New tutorial order: carry a tree, place it, the waiting first customer buys it at the counter, then open the Lot Manager and order; `Tutorial.lua`, `CompanyTutorial.lua` and `Tutorial.client.lua` follow it; saves part-way through the old tutorial move to a valid step (versioned).
    - (c) A save's first delivery is instant and one customer already waits when the character arrives; later deliveries keep `GameConfig.DeliverySeconds` 30.
    - (d) Headless tests for the grant, the step move and the instant first delivery; Studio: fresh save from join to "tutorial done" PASS, a rejoin grants nothing twice.
- [ ] **CM2-ONB3B Ground trail and big first sale** (ideas 3, 4) · M (plan; client visuals, no grants) · Depends: ONB3. Goal: the player always sees where to go and feels the first sale. Accept:
    - (a) A glowing ground trail (beam or footprints) runs from the character to the current tutorial target (bay, spot, counter, Lot Manager) and follows it; it ends with the tutorial; today's arrow and highlight stay.
    - (b) The first sale of a save plays a coin burst, a ka-ching sound (Roblox licensed library), a rolling cash counter and a short confetti or snow burst, once per save (the server flags the first sale).
    - (c) `probe` 0 on the HUD during both; Studio desktop PASS, phone readings PASS or queued per `cm2-task`.
- [ ] **CM2-ONB6 Welcome gift for ad joiners** (idea 12) · L (plan; grants) · Depends: ONB3B. Goal: ad visitors get a cosmetic gift once. Accept:
    - (a) The server reads `player:GetJoinData().LaunchData`, accepts only the value the plan fixes (length-capped, parsed safely), and grants one cosmetic item (our own decor; no cash, no boost) once per player, idempotent, recorded in the profile.
    - (b) A short "welcome gift" notice through a string key; no gift for other launch data.
    - (c) The plan first checks whether the booked campaign carries launch data; if not, it stops there and the planner files the owner decision (what triggers the gift) in "Für den Owner am PC".
    - (d) Headless tests for parsing and the once guard; Studio with simulated launch data PASS.
- [ ] **CM2-RC8 Release candidate before the ad** · S (Studio runs and docs only) · Depends: the 0f and 0e tasks done by Thu 2026-12-03 and any fix task filed for them. Accept: as CM2-RC6 (standard checks, `runPlaytest {mode="full"}` and `{mode="soak"}` PASS, `art.luau verify` 0 pending 0 failed); `docs/RELEASE_CHECKLIST.md` B6b, the backlog header and "Für dich am PC" name the SHA and the owner step "publish from the one Studio place (fresh `rojo serve default.project.json`, then File → Publish to Roblox) before Fri 2026-12-04 21:00 CET"; PROGRESS lists which ONB tasks are in it. A FAIL keeps it open and the `planner` files a fix task before it.
- [ ] **CM2-ONB4 Next goal in the HUD and an early unlock** (ideas 6, 7) · L (plan; rewards) · Depends: RC8. Goal: a visible goal at all times and a reward in the first 3-5 minutes. Accept: (a) a HUD goal card with text and progress bar (e.g. "Sell 5 trees" → next species), goals from one config ladder, progress on the server; (b) the first goal pays out within 3-5 minutes of a fresh save (measured in Studio), claim idempotent; (c) `probe` 0 desktop and phone; headless ladder and claim tests; Studio PASS.
- [ ] **CM2-ONB5 Return hooks** (ideas 9, 10, 11) · M (plan; read-only state, no grants) · Depends: ONB4. Goal: a reason to come back. Accept: (a) a session-end card (from the save menu and wherever Roblox lets the game show one before leaving) shows the next Advent door and the daily reward day-2 preview; (b) a welcome-back screen on a returning save lists what is waiting (Advent door, daily reward, quest board, bay stock, next goal), no offline earnings; (c) an experience-notification opt-in through `ExperienceNotificationService` (shown once after the first sale, a decline is respected); sending needs an owner-created notification string and Open Cloud key, filed as a PC entry; (d) Studio PASS.
- [ ] **CM2-ONB7 Other players visible** (idea 8) · M (plan) · Depends: ONB5. Goal: the village feels alive. Accept: (a) a sign over each occupied lot with company name, star rating and level (server state, no new remote write); (b) a small village leaderboard (top 5 on this server) on the HUD or the square; (c) `probe` 0, phone readable, Studio with 2 players PASS.

**Launch item 0d: vibe pass** (owner 2026-11-28 evening): done (VIBE1, VIBE2, VIBE2B–2D, VIBE3, VIBE3W, VIBE5, RAILSKIN, UISKIN, RC5FIX, HANG41, UIPOLISH, RC5, RC6; archive `docs/archive/BACKLOG_DONE_2026-11-29.md`), except:
- [ ] **CM2-VIBE4 Full UI redesign** (owner 2026-11-28, DECISION_LOG "full UI redesign in cream/beige" and "UI v2 from Figma, static skins uploaded") · plans `docs/plans/CM2-VIBE4*.md` · *Status 2026-11-29: 4a–4g merged into `main` (branch `ui/vibe4` had 0 unmerged commits, deleted by CM2-CLEAN1) and live in RC7; open: the VIBE4b–g Studio steps (PROGRESS, known open checks) and the phone readings → 22a4 CM2-UIP, which ticks this line. Accept (a)–(f): archive "Archived by CM2-BLIDX".*

- [ ] **CM2-49T Record the owner's phone time for line 14** (Danach of PC-12) · S (docs only, no plan, no Studio run) · Depends: PC-12. Goal: the reviewer writes a PROGRESS.md entry "line 14 phone time (owner hand-test)" with the owner's time, device and remarks from the chat, and a status line under line 14. Accept: (a) the PC-16 pick is already in DECISION_LOG (2026-11-28); if the owner reports in chat that the game is published, the reviewer adds that date to that entry in the same commit; (b) time ≤ 3:00 → line 14 ticked and Gate A closed in the status header; time > 3:00 → line 14 stays open and the `planner` adds an M fix task right after line 14 (shorten the slowest step the owner names; delivery ETA and customer arrival values from `GameConfig` in the plan), placed at item 1 of the "1st Advent launch list", right after CM2-SUPP.
N6. **Launch order with art wiring.** After each launch-order task one art task whose Depends are met runs (MODEL rule 4); the "1st Advent launch list" above sets the Gate B order (done steps and the old chain: archive).
   - Gate C (after item 1; target start 2026-12-06): deferred launch items first (CM2-BLIDX and CM2-CHECK moved to 0e by the owner 2026-11-29): 21 **CM2-G18** → **CM2-13D** → **CM2-44** → **CM2-ARTREF**; then 26 **CM2-35** → 27 **CM2-32/33** → 27a **CM2-G9c** → 27b **CM2-G9d** → 28 **CM2-45b** → 29 **CM2-28** → 30 **CM2-45c** → 31 **CM2-50**; then "After launch": 25a **CM2-SPLIT-a** → 25b → 25c → 22b **CM2-UI-TPL** (template repo only) → 32–37.
   - CM2-SLIM before CM2-47 and CM2-48 (due rule) and whenever its due rule fires.
N7. **Owner actions outside a task**: the friends test (line 15, `docs/archive/FRIENDS_TEST.md`), unblocked since N3b passed; the Roblox group ID for line 18 (optional, the bonus stays hidden while it is 0); liked/disliked UI screenshots for line 22a (optional; CM2-UI needs no image uploads since 2026-11-26).

**Gate A — core loop and friends test (target 2026-11-26)**
1–13d, 14a, 15. [x] Done 2026-11-22 to 2026-11-26 (list and full lines: `docs/archive/BACKLOG_DONE_2026-11-29.md` and older archives).
   - Probe scope (planner decision 2026-11-25, standing): H4 runs skip the Roblox `TouchGui` and judge the rail overlap rule on its shown buttons, not the transparent `Rail` ScrollingFrame box; a real button overlap stays a violation.
14. [ ] **CM2-49 Short guided tutorial** · M · Depends: CM2-N2, CM2-40. First save only: order trees → stock them → check out the first customer, with arrows and one-line hints, skippable, never shown again for that save. Accept: headless test that tutorial progress is server-owned and survives a rejoin; Studio: a fresh save completes the tutorial in under 3 minutes on the phone simulator.
    - *Status: done in code; headless Accept and every functional and layout step on iPhone 7 PASS (Studio af5facc4). The time is the owner hand-test PC-12, recorded by CM2-49T, which ticks this line (history: archive).*

**Gate B — Go/No-Go build (2026-11-28)**
16–18, 18f, 18g, 18a2, 18a3, 18a5–18a7, 22a1, 22a2, 22a3b, 22a3c, 23, 23a, 24, 25. [x] Done 2026-11-24 to 2026-11-28 (CM2-G9, G12 with PP and G12b, G11, FLICK, FAST, TUTHOOK, SUPQ, 14WR, LEAK22, HOOKSA, UI1, UI2, UI3D, UI3M, CM2-47, 47D2, 48, 50a; archives). Carried over: the group ID stays 0 (bonus hidden) until the owner supplies it.
18a. [ ] **CM2-SUP Supplier order panel as in the reference** · L · server and desktop client done (plan `docs/plans/CM2-SUP.md`); phone readings → 18a4 (b), (c), which ticks this line. Full Accept: archive.
18a1. [ ] **CM2-SUPC Queued client readings (CM2-SUP, A1, 45, GATEW, 14W)** · S · desktop PASS (a8b89ea); phone readings → 18a4, which ticks this line. Full Accept: archive.
18a4. [ ] **CM2-SUPP Phone and locale readings of the CM2-SUPC batch** (planner 2026-11-27, Danach of PC-14; launch list item 1) · S (Studio readings and docs only; no code) · Depends: PC-14, 18a2, 18a3 (both done). Goal: close the readings CM2-SUPC and CM2-43 left open, on one build, at the PC-14 phone size and German locale. Every tap goes through the Studio-only client `StudioUiHook` `press` (CM2-UI1; no GUI clicks needed). Saves (create, play, delete in (c)) may go through the server `StudioTestHook` `saveAction` with the shape in `docs/TEST_PLAN.md` ("Hook `saveAction` argument shape", CM2-HOOKSA; the earlier BadArgument came from callers using another shape) or through the client `SaveAction` remote. Accept, each reading recorded with PASS/FAIL in PROGRESS.md:
    - (a) Gate: client `ViewportSize` ≈ 666x374 (or the PC-14 phone) and `LocalizationService.RobloxLocaleId` starts with "de"; if the size is wrong, stop and reopen PC-14; if only the locale is wrong, run (b)–(f) and mark (h) BLOCKED.
    - (b) CM2-SUP at phone size: step-8 `SupplierTab` instances; every row control AbsoluteSize.Y ≥ 44 and inside the page; `AddRecommended`, `OrderTrees` (cash drops once by the cart total), `ModeSell`, `Max` + `Sell` (cash rises by the refund; the row Qty label then reads the clamped value, CM2-SUPQ).
    - (c) Tutorial target, on a fresh save created for this step and deleted after (enough cash and stock, unlike "Playtest A"): `resetTutorial`, open the Supplier page, `AddRecommended` fills the cart, then the tutorial target moves from `AddRecommended` to `OrderTrees`.
    - (d) CM2-A1 at phone size: Dec 3 "Advent (3)", `Door_1`..`Door_3` active, `Door_4`..`Door_24` locked, doors ≥ 44 px inside the panel, `Door_1` tap, Dec 25 hidden.
    - (e) CM2-45 at phone size: button, panel, Title, Countdown, Buy ≥ 44 px inside the panel, Buy, Dec 6 hidden.
    - (f) CM2-GATEW: the name board readable from the road at phone size. CM2-14W: the `#n` label above each car readable at phone size; on all 6 plots (both road sides) truck cab toward the road and car nose into the lot.
    - (h) CM2-43 (line 22): with the German locale the UI reads English; supplier buy rows show "HIGH DEMAND"/"LOW DEMAND" in the info text; a cart over the preview limit reads "Your order: ..., + N more".
    - (g) The reviewer removes each passed entry from "Studio-Test ausstehend" (CM2-14W only when CM2-14WR has also passed) and ticks 18a, 18a1, 19, 20 and 22 when their readings pass; a FAIL keeps that line open and the `planner` files a fix task right after 18a4.
19. [ ] **CM2-A1 Advent calendar** · L · server (schema 22, step 71) and desktop client done (plan `docs/plans/CM2-A1.md`); phone readings → 18a4 (d), which ticks this line. Full entry: archive "Archived by CM2-BLIDX".
20. [ ] **CM2-45 Event framework and 1st Advent event** · L · server (schema 23, step 72) and desktop client done (plan `docs/plans/CM2-45.md`); phone readings → 18a4 (e), which ticks this line. Full entry: archive.
21. [ ] **CM2-G18 Audio: HQ radio, music, effects, volume** · L (per-player volume is a new persisted profile field; `planner-high`) · Depends: CM2-40. Background music and the music volume moved to CM2-MUSIC (0b, owner 2026-11-28); this line keeps the radio, effects and effects volume and reuses the CM2-MUSIC setting store. Goal: an optional radio prompt at the HQ, audible only on the own plot; music and effects from Roblox's licensed audio library; separate music and effects volume, saved per player. Accept: every audio ID with source and licence in `docs/AUDIO.md`, none copyrighted or unlicensed; headless: the volume fields migrate with defaults, clamp to 0–1, are rate-limited, survive a rejoin; Studio: the radio plays only inside the own plot area, the two sliders work separately and keep their values after a rejoin; standard checks and `runPlaytest {mode="full"}` all PASS.
    - Moved 2026-11-27 (owner launch list): out of the 1st Advent launch; first task of Gate C.
22. [ ] **CM2-43 English-only strings and accessibility** · S · code, headless and desktop part done (be0adc9, 510a5c7); German locale and "+ N more" → 18a4 (h), which ticks this line. Full entry: archive.
   - Note (CM2-G14 review): bay labels (`BayFree`, `BayArriving`, `BayContents`) re-localize only on `AttributeChanged` while the server rewrites the English `Text` every 1 s, so a non-English client shows English on unchanged bays; fix before the language switch (re-localize on `Text` changes, or the server skips unchanged text).
22a. [ ] **CM2-UI Final UI redesign: own polished style** · M · split into 22a1–22a4 (planner 2026-11-27); ticked when all four pass (22a1, 22a2 done; open 22a3 through 22a3d, and 22a4). Full Accept (a)–(g), with the values of (b), (c), (e), (f) that 22a3d and 22a4 read: archive "Archived by CM2-BLIDX".
22a3. [ ] **CM2-UI3 Compact phone layouts** · M · part 1 done (plan `docs/plans/CM2-UI3.md`; (a), (c), (d)); (b) split into UI3D, UI3M (done) and UI3H; ticked when 22a3d passes. Full entry: archive.
22a3d. [ ] **CM2-UI3H Phone HUD at most 20 % of the screen** (planner 2026-11-28, from 22a3 (b)) · M (client layout; behaviour change only if PC-15 picks option 1) · Depends: PC-15 (owner decision), 22a3c (done). Post-launch update (changes `src` after the RC `debc1cb`). Goal: meet the HUD limit the way the owner chose in PC-15. Accept:
    - (a) Headless `UiTheme_Test`: for every `PHONES` size, the HUD boxes counted as PC-15 decides (rail, money bar, stocking bar, hint bar) together ≤ the PC-15 limit of the screen area, each ≤ its CM2-UI3 baseline; rail buttons 44–52 px.
    - (b) Option 1 only: the new key in `Localization.lua` (English) or a Frame-built glyph; tutorial hints still point at a visible target (headless test); desktop rail unchanged.
    - (c) Studio desktop: H4b probe 0 violations; `runPlaytest {mode="smoke"}` PASS (full run if option 1 changes the tutorial). Phone readings go to 22a4 CM2-UIP.
22a4. [ ] **CM2-UIP Phone and tablet readings of CM2-UI** (planner 2026-11-27) · S (Studio readings and docs only) · Depends: PC-14 (the owner selects a phone, then a tablet device when the chat says "CM2-UIP Tablet"; PC-14 step 5), 22a3b, 22a3c (both done), 22a3d; runs right after 22a3d and also reads their phone boxes. Goal: the 22a (e) Studio part on phone (iPhone 7 or the PC-14 phone) and tablet. Accept: with each 22a (c) screen opened through `StudioUiHook`: H4b probe 0 clipped, overlapping and truncated; 0 shown `GuiButton` without UIScale, UICorner and UIStroke; touch targets 44–52 px; all inside the safe area; the plot picker at the shortest phone size without overlap. Phone first; if the tablet is not selected, the tablet part is BLOCKED, the `planner` files a PC entry for it and 22a stays open. The reviewer records each reading in PROGRESS.md and ticks 22a when 22a1–22a4 pass; a FAIL gets an M fix task from the `planner` right after 22a4.
22b. [ ] **CM2-UI-TPL Swarve UI pack as an optional add-on in the template repo** (owner 2026-11-25/26; template repo only, never in our game) · M · after launch, after 25c. Full entry: `docs/archive/BACKLOG_DONE_2026-11-28.md` ("22b CM2-UI-TPL").
25a–25c. **Luau files over 800 lines** (from CM2-SLIM; after launch, N6 "After launch"). Pure refactors, no behaviour, remote, error-code, string-key or save-field change; common Accept and file lists: archive "Archived by CM2-BLIDX".
- 25a. [ ] **CM2-SPLIT-a Split Localization and WorldService** · M · Depends: CM2-50a. Full entry: archive.
- 25b. [ ] **CM2-SPLIT-b Split main.server, CustomerNpcService and StudioTestService** · M · Depends: CM2-SPLIT-a. Full entry: archive.
- 25c. [ ] **CM2-SPLIT-c Split CompanyStateService, BusinessState and their tests** · L (`planner-high`; save, money and inventory paths) · Depends: CM2-SPLIT-b. Full entry: archive.

**Gate C — by the 2nd Advent (2026-12-06)**
26. [ ] **CM2-35 Analytics and appeal** (covers CM2-35, CM2-G8, CM2-27 appeal part) · M · Depends: CM2-N2. Analytics tab as in the reference (cards, sales chart, best sellers, more stats, decor block); in the demand model lot appeal (trees on display, species × size variety, cap from lot size) raises price tolerance (+2 % observed) and decor appeal adds sightseers and tips. Accept: both metrics in Analytics; unit tests for appeal growth over time and its effect on the accepted price; the tab shows server values exactly and history stays bounded.
27. [ ] **CM2-32/33 Decor catalog, layout mode and stock zones** (covers CM2-32, CM2-33, CM2-G13, CM2-42) · L · Depends: CM2-G9, CM2-35. Catalog bought with cash, items placed from a crate (consumes `decorInventory` (CM2-A1)), move/rotate/put away/clear all, a decorate inventory with search; stock zones with species and height filters and priority; a free movable HQ (checkout and staff move with it) blocked by other structures. Launch decor: small Part-built items (PRODUCT_SPEC Art) until MODEL tasks deliver more. Accept: each item shown in Studio and covered by server validation tests (overlaps, plot bounds); placements persist.
27a. [ ] **CM2-G9c Lot Manager at the HQ computer** · L · Depends: CM2-G9a, CM2-G9b. G9a only unlocks the hire ("Standby"). Goal: a hired Lot Manager appears as a visible original avatar, walks to an HQ computer and orders trees through the player's server supplier-order path (server quotes and costs, company cash, storage and bay limits, never a client cost). Accept: headless: its orders debit cash once per order (idempotent ids), stop when cash, storage or bays are short, never exceed the player's order limits; the Employees status leaves "Standby"; Studio: the avatar walks to the computer and a delivery it ordered arrives; `runPlaytest {mode="full"}` all PASS.
27b. [ ] **CM2-G9d HQ unlock content** · L + MODEL · Depends: CM2-G9a, CM2-G9b; before line 29 (the balance pass needs it). Goal: the inactive HQ unlocks become real: new species per HQ tier (`newSpecies`, own names, wholesale by the 5x rule, supplier rows by HQ level, original tree models) and the 2nd/3rd checkout station (`checkoutStations`) with its own queue and Cashier. Accept: headless: supplier rows only at the required HQ level, server prices by the 5x rule, each station serves its own queue, sales idempotent; the unlock entries `active = true`; models pass the modeler self-review; Studio: HQ 2 shows the new species at the supplier and a second station serves customers; `runPlaytest {mode="full"}` all PASS.
28. [ ] **CM2-45b 2nd Advent event content** (part of CM2-45) · M · Depends: CM2-45. Content for 2026-12-06 in the event config (content = a new `EventConfig.Events` entry). Accept: Studio, clock on 2026-12-06, shows the new shop; the 1st event's items stay.
29. [ ] **CM2-28 Balance pass and anti-exploit economy tests** · M · Depends: CM2-G9, CM2-35. Replace PROVISIONAL values observed meanwhile; a simulated 2-hour economy run per tier stays inside target cash/reputation curves. Accept: simulation test in the headless runner; every changed value carries its evidence tag.
   - Note 2026-11-22 (planner, CM2-N2, CM2-G15): high abandoned-visit rate (R 25/38, S 40/70 abandoned, 0 walk-outs, i.e. non-conversions); review demand and conversion values in this pass. Walk-outs and abandoned visits leave no review (CM2-G15).
30. [ ] **CM2-45c 3rd and 4th Advent event content** · M · Depends: CM2-45b. For 2026-12-13 and 12-20 (content = a new `EventConfig.Events` entry each). Accept: as order 28 for each date.
31. [ ] **CM2-50 Final integration and regression** · S · Depends: everything done before. Accept: full Studio script PASS on the release commit, recorded in PROGRESS.md.

**MODEL tasks** (references in `docs/art/quality-reference/`; Blender with the skill `cm2-modeling`, DECISION_LOG 2026-11-22). All art below except CM2-44 and the 2026-11-26 owner requests is modelled, imported (N5) and ticked. Captures and FPS gate no tick (owner 2026-11-25). Wiring tasks and CM2-44 alternate with the launch order (N6). A wiring task changes no server rule, save field or remote; it uses `ArtLibrary` art when present, else today's primitive (headless test with a fake `ArtLibrary`); in Studio a checkout without `.rbxm` still shows the primitives and `runPlaytest {mode="full"}` all PASS.
- [x] Done (full lines in the archives): CM2-AP (R2), ART1, ART2, CM2-10 (10a–10c), 10W, 10D, 10DW, 10I, 10IW, 12, 12W, 13 (13a, 13b), 13W, 14, 14W, GATE, GATEW.
- [ ] **CM2-ARTREF Look check of the modelled art against the reference screenshots** · MODEL (review only) · Depends: PC-1. Goal: the `modeler` compares the previews of all 41 assets (`assets/art/previews/`) with the screenshots in `docs/references/roblox-game/` (silhouette, proportions, palette, detail; checklist `docs/art/quality-reference/`), changing no `.blend`, mesh, preview or config. Accept: a PROGRESS.md table, one row per asset (art path, screenshot, "match" or "deviation: <what>"); each player-visible deviation becomes a rework task (MODEL) here with a re-upload (PC-1 decision); nothing committed under `docs/references/`; standard checks unchanged.
  - Moved 2026-11-27 (owner launch list): Gate C, 4th (after CM2-G18, CM2-13D, CM2-44).
- [ ] **CM2-44 Art pass and removal of all Codex/CC0 models** · MODEL · Depends: CM2-12W, CM2-13W, CM2-14W (all done). Accept: no model from `assets/third_party/` remains in the place.
  - Moved 2026-11-27 (owner launch list): Gate C, 3rd (after CM2-G18, CM2-13D).
  - Note 2026-11-23 (CM2-10W split): CM2-10W removed only the world placements of the CC0 scenery, the market alley (incl. `MarketGazebo`) and the primitive showcase and forest trees. Left for CM2-44: the other CC0 uses (stand `MarketStarter`/`MarketPavilion`, `FenceWooden` as the CM2-13W fallback), deleting the CC0 templates from the place's `ArtAssets`, the `AssetCatalog` clean-up and the CC0 folders in `assets/third_party/` (removed by CM2-CLEAN1, git history keeps them). The Swarve licence record was removed too (CM2-CLEAN1); the game uses none of it (owner 2026-11-26).

Owner requests 2026-11-26 (chat), order in N6. Common rules: the MODEL tasks follow `cm2-modeling`, `asset.json` budgets, `verify`, the modeler self-review against `docs/art/quality-reference/`, upload and normalize (N5 pipeline) with the `.rbxm` committed; Studio runs now (world geometry); captures and FPS gate nothing. Night-light budget: after 10DW step 61 counts 56 `NightLight`s (CM2-10DW, 2026-11-28); after 10IW at most 66, and step 61 asserts the exact new count. Models hold no Light; wiring adds them.
- [ ] **CM2-13D Desk setup for the HQ computer in every tier** (owner request 2026-11-26) · MODEL (tier A; reworks the four CM2-13a HQ models) · Depends: CM2-13, CM2-13W · Gate C, 2nd (after CM2-G18). Goal, limits and Accept: `docs/archive/BACKLOG_DONE_2026-11-28.md` ("CM2-13D").

**After launch**
32. [ ] **CM2-R4 Strict Luau types for all of `src/shared`** · S · Depends: the Roblox definitions file in CI. Accept: `luau-lsp analyze` passes for all `src/shared` modules in CI.
33. [ ] **CM2-GAMEPAD Gamepad support** (PRODUCT_SPEC: after launch) · M.
34. [ ] **CM2-LANG In-game language switch (DE, ES, …)** · M.
35. [ ] **CM2-XSERVER Cross-server teammate matchmaking** · L.
36. [ ] **CM2-G17 Season pass** (design first; not in the launch shop list) · S · Depends: owner approval for any paid feature. A free and a premium track fed by sales and quests. Accept: design doc only; the premium track and Robux products stay disabled (PRODUCT_SPEC) until the owner explicitly approves.
37. [ ] **CM2-ROLLS Paid random rolls (version 2)** with disclosed odds and `PolicyService` restrictions · L · needs an owner decision at the time.
37a. [ ] **CM2-47D1 Confirm gamepass ownership before granting** (optional hardening, low priority; planner 2026-11-28) · L (purchases; `planner-high`) · Depends: CM2-50. Full entry: archive "Archived by CM2-BLIDX".
37b. [ ] **CM2-LOC13 Add the remaining Roblox auto-translation languages** (owner OK 2026-11-28, "Ja, später") · S (Creator Hub only, docs) · Depends: the launch; run with RELEASE_CHECKLIST B5.5. Full entry with languages, Accept and executor hint: `docs/archive/BACKLOG_DONE_2026-11-28.md` ("37b, 37c, 37d").
37c. [ ] **CM2-TRAFFIC Customer cars drive the village road; ambient traffic** (deferred by the owner 2026-11-28 ~15:10; needs the owner's OK to schedule, hasseln never picks it before) · L · plan `docs/plans/CM2-TRAFFIC.md`. Full entry: archive ("37b, 37c, 37d").
37d. [ ] **CM2-NPCSNAP Customer snaps at the queue corner** (planner 2026-11-28, RC4 step-37 flake; after launch, low priority) · L (cause unknown; `planner-high`) · Depends: CM2-RC4. Evidence, candidates and Accept (a)-(d): archive ("37b, 37c, 37d").

**Unapproved owner ideas** (recorded only; no tier, no order; hasseln never picks them; each needs the owner's explicit OK, then the planner files a task)
- **Video/trailer mode** (owner chat 2026-11-28, idea): hide the HUD and use a free or follow camera to record TikTok clips. Overlaps with 43 CM2-V2-HIDE (HUD only). Not approved.

**Version 2 update** (owner decision 2026-11-26: the reference features found missing in the comparison of 2026-11-26 come in the first update after launch, not before release). Not in the launch order; hasseln takes them only after line 31 CM2-50 and the launch, in this order. Robux items: the owner creates the products; engineering wires them by ID with idempotent receipts (as CM2-46).
38. [ ] **CM2-V2-SPT Robux special trees orderable** · L · Depends: CM2-SUP, CM2-G9d. Full entry: archive "Archived by CM2-BLIDX".
39. [ ] **CM2-V2-PDC Premium decor works** · L + MODEL · Depends: CM2-32/33. Full entry: archive.
40. [ ] **CM2-V2-MOVE Move a display tree** · M · Depends: CM2-G14. Full entry: archive.
41–43. CM2-V2-ORD, V2-SNOW, V2-HIDE moved to launch item 0c and done (2026-11-28).
44. [ ] **CM2-V2-GIFT Gift button in the shop** · L (Robux, other player; the owner creates gift products) · Depends: CM2-46. Full entry: archive.
45. [ ] **CM2-V2-QSKIP Skip a quest for 5 Robux** · M (Robux) · Depends: CM2-G11. Full entry: archive.

### Owner inputs that unblock tasks
Open: PC-1, PC-12, PC-14, PC-15, the Roblox group ID (line 18, optional), friends-test players (line 15), liked/disliked UI screenshots in `docs/art/ui-reference/` (22a, optional); the video/trailer idea waits for owner OK. Resolved PC entries: "Für den Owner am PC", `Erledigt`.

## Milestone gates
- P0: tools, unit tests, safe persistence and network foundation.
- P1: order -> delivery -> display -> NPC checkout -> rejoin playable in Studio.
- P2: realistic demand, customer behavior and staff automation.
- P3: upgrade/decor/quests/analytics implemented and persisted.
- P4: shared company, UI, input and localization verified.
- P5: original art polish, seasonal event, security and QA; no release without approval.
