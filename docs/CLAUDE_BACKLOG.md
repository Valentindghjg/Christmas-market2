# Claude Code — development backlog
Updated: 2026-12-02 (planner, CM2-SLIM run 13: entries of tasks that start after CM2-RC9 moved unchanged to `docs/BACKLOG_LATER.md`, with stub lines (ID, tier, Depends) here; PASS text of the Studio queue, CM2-UISCAN, the HQART rules and older header and PC text archived in `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`). Earlier updates of this line: git history of this file. Older done text: `docs/archive/BACKLOG_*.md`.
**hasseln picks from `docs/BACKLOG_INDEX.md`** and then reads only the chosen task's entry (`grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md`; a stub line here ending "Full entry: `docs/BACKLOG_LATER.md`" means the full entry is there). Index rule: "How to work".
Für dich am PC: **before the next run, resolve the PC entries below in their order: PC-22, PC-24, PC-12, PC-25, PC-14 (stay at the PC; set the phone only when the chat asks), PC-1 (Gate C); PC-20 comes up only in the CM2-44 run.** The run order is "Next run" below. **You publish release candidate CM2-RC8 from the one Studio place before your ad campaign (Fri 2026-12-04 21:00 CET to Sun 2026-12-06 21:00 CET), with "Restart servers for updates" (profile v2, CM2-SAVESTAT)**; what of ONB3B, UIHALF, PLACEBAR, ONB6 and STORM is done by Thu 2026-12-03 goes into it (0f, ONB1 and BROWSE are done and in it). Right after that publish, do the CM2-KID1/KID2 live checks listed in the CM2-RC8 entry. CM2-RC9 (netting machine, 0g) you publish before Sun 2026-12-06. Your Hub steps (`docs/RELEASE_CHECKLIST.md` B7): delete the API key "CM2 Place Publish"; archive the accidental private duplicate (universe 10779671861, optional); set devices (B5.5); under-16 access (1,000-Robux fee) is your decision. Next releases: B6b, from the one Studio place (fresh `rojo serve default.project.json`, checks, Publish to Roblox); then CM2-LOC13.
Status: **launched, public (16+) since 2026-11-29**: live version 320 = RC7 `8033c74` (place 92354134900807, universe 10777859950; DECISION_LOG 2026-11-29 "Released"); the duplicate universe 10779671861 is private. Every task lands on `main` as an update the owner publishes per RELEASE_CHECKLIST B6b. Binding order = "Launch order"; pick order = the index.
- Open in Gate A: only line 14 (phone time: PC-12 → CM2-49T). Open PC entries: the section below, in its order. Done: PC-23 (2026-12-02); PC-21, PC-19, PC-18 (2026-12-01).
- Done except phone or locale readings (not ticked): 18a, 18a1, 19, 20, 22 (ticked by 18a4 CM2-SUPP, needs PC-14); 22a3 (code done 2026-12-02 by CM2-UIHALF, which absorbed 22a3d CM2-UI3H; phone readings queued for 22a4 CM2-UIP; PC-15 resolved 2026-12-02); 22a and CM2-VIBE4 (by 22a4 CM2-UIP).
- **Release process (owner 2026-11-29):** exactly one Studio experience (place 92354134900807); the owner publishes it after the B6b checks; no release files, no `release.project.json` publish, no worktrees. Test code from `default.project.json` is inert live (code reading, DECISION_LOG 2026-11-29). While the owner runs B6b, agents leave the working tree alone (no checkout, reset or stash).
- **Next run** (planner refresh 2026-12-02; owner priorities unchanged: 0f is done, then 0e, then 0g with its dates; PC follow-ups first where the dated releases allow): **CM2-SLIM** (due) → **CM2-ONB3 (d)** (done 2026-12-02, Studio PASS) → hasseln step 1 checks the open PC entries → **CM2-G18S** (Danach of PC-24; S, sound IDs; its Studio steps ride in the batch) → **Studio batch** over "Studio-Test ausstehend" (Danach of PC-22; hasseln step 7.0 pulled forward, the run's one full run) → **CM2-49T** (Danach of PC-12, docs only) → 18a4 **CM2-SUPP** (Danach of PC-14; the chat says "PC-14 Telefon" first; also the phone steps of the batch, then "PC-14 Desktop") → CM2-ONB3B (done 2026-12-02) → **CM2-UIHALF** → **CM2-PLACEBAR** (owner 2026-12-02, DECISION_LOG "HUD at half size"; aim at RC8) → CM2-ONB6 → CM2-STORM → **CM2-RC8** (cut Thu 2026-12-03, publish before Fri 2026-12-04 21:00 CET) → **CM2-PLACEICONS** (Danach of PC-25; no RC8 blocker) → 0g CM2-NET1 (schema 26) → NET2 → NET3 → NET4 → CM2-PEDS → **CM2-RC9** (publish before Sun 2026-12-06) → 22a4 **CM2-UIP** (22a3d CM2-UI3H merged into CM2-UIHALF 2026-12-02) → CM2-LMTABS → CM2-HQFX → 0h CM2-DECO1 → DECO3 → DECO2a → DECO2b → DECO2c → COCOA1 → DECO2d → DECO4a → DECO4b → RADIO1 → ONB4 → ONB5 → ONB7; then Gate C (N6: CM2-44 with PC-20, CM2-ARTREF, CM2-35a once RC8 is published, target start 2026-12-06). A task whose PC entry is open is skipped that run.
- Owner decisions in force: reduced launch scope per Go/No-Go (2026-11-28); no Swarve pack in the game, it stays an optional template add-on 22b (2026-11-26); FPS measurements and captures gate no tick (2026-11-25).
- Hygiene: CM2-SLIM run 13 (2026-12-02) moved the owner entries up to 2026-11-27 out of DECISION_LOG (now about 64 KB) and the entries of tasks after CM2-RC9 to `docs/BACKLOG_LATER.md`. GitHub issues stay open until the owner closes them.

## Für den Owner am PC
Blockers only the owner can resolve (Studio, Rojo plugin, access, tools, decisions). The `planner` writes them during `hasseln` in the format of `.claude/skills/hasseln/SKILL.md`; the next run checks each `Prüfen` first, then starts its `Danach` task.

### PC-22 Roblox Studio maximiert und sichtbar lassen, damit Play eine echte Bildschirmgröße hat (Desktop-Ablesungen)
- Status: offen
- Art: studio
- Problem: Der Play-Client liest `workspace.CurrentCamera.ViewportSize` = 1x1 (seit 2026-12-01 in jedem Lauf; Edit liest 1564x730). Folgen: die Engine zeigt keine ProximityPrompts (Taste E tut nichts), und jede Desktop-Ablesung fällt ins gestapelte, schmale Layout. Deshalb fehlen die Desktop-Ablesungen von CM2-UIREF-LMb, -LMc, -HUD, CM2-SAVESTAT, CM2-PRICEFIT, CM2-UIREF-ICONS, -ICONSb, -ICONS2, -ICONS3 und CM2-G18 (Schritt 2).
- Deine Schritte:
  1. Roblox Studio maximiert und sichtbar lassen: nicht minimiert, kein anderes Fenster davor, die Play-Ansicht nicht als winziges Fenster abgedockt.
  2. Während des Laufs den Bildschirm nicht sperren und keinen Bildschirmschoner laufen lassen.
  3. Unter Test → Device kein Gerät gewählt lassen (Desktop), bis der Chat „PC-14 Telefon“ meldet.
  4. Im Chat schreiben: „PC-22 erledigt“ (PC-23 ist erledigt 2026-12-02).
- Prüfen: der Playtester liest in Play die Client-`workspace.CurrentCamera.ViewportSize` größer als 800x500.
- Blockiert: die Desktop-Ablesungen in „Studio-Test ausstehend“ (die oben genannten Einträge)
- Danach: der Studio-Batch („Studio-Test ausstehend“), direkt nach CM2-ONB3 (d) und CM2-G18S
- WIP-Branch: none
- Seit: 2026-12-01, hasseln

### PC-24 Zwei kurze Effekt-Sounds aus der Roblox-Audio-Bibliothek auswählen (CM2-G18)
- Status: offen
- Art: entscheidung
- Problem: Der Code von CM2-G18 liegt auf `main` (2a540a8), aber nur der eingebaute Klick spielt (`GameConfig.SoundEffects.SoundIds = {}`). Schritt 0 fand nur 1 von 3 lizenzierten Effekt-Sounds: Notice 17208361335 „Roblox GUI - Notification High“ von Roblox bestand. Für Cash und Error gab es keinen Kandidaten von einem erlaubten Ersteller (Regel in `docs/AUDIO.md`); „ERROR 264“ von 7135127272 ist 94,8 s lang, viel zu lang (höchstens 3 s).
- Deine Schritte:
  1. In Roblox Studio Toolbox → Audio (oder im Creator Store) für „Cash“ (Kasse oder Münze, höchstens 3 s) und „Error“ (kurzes Summen, höchstens 3 s) je einen Sound von Roblox oder einem erlaubten Ersteller (`docs/AUDIO.md`) aussuchen.
  2. Die Asset-IDs im Chat schreiben als „PC-24: Cash <id>, Error <id>“ (optional auch Notice 17208361335 bestätigen oder ablehnen).
  3. Nichts kaufen.
- Prüfen: der Owner hat die IDs im Chat geschrieben, oder `docs/AUDIO.md` listet freigegebene IDs für mindestens 2 Schlüssel.
- Blockiert: CM2-G18S, und darüber der Haken von CM2-G18
- Danach: CM2-G18S (direkt nach CM2-ONB3 (d); seine Studio-Schritte 1-8 laufen im Studio-Batch)
- WIP-Branch: none
- Seit: 2026-12-02, hasseln

### PC-12 Tutorial auf dem Telefon selbst spielen und die Zeit stoppen (CM2-49, Zeile 14)
- Status: offen
- Art: studio
- Problem: Gate A hängt nur noch an der Spielerzeit von Zeile 14 („ein neuer Spielstand schafft das Tutorial auf dem Telefon-Simulator in unter 3 Minuten“), die nur ein Mensch messen kann (alle Funktionsschritte PASS). In der Go/No-Go-Zusammenfassung (CM2-50a) als „out“ geführt; die Zeit schließt Gate A nachträglich. Seit CM2-ONB3 (auf `main`, noch nicht veröffentlicht) beginnt das Tutorial mit Starter-Bäumen; gemessen wird mit `main`.
- Deine Schritte:
  1. Roblox Studio mit dem Projekt-Place öffnen, genau ein Rojo verbinden (Port 34872; ein `rojo.exe`, `rojo serve default.project.json`), `main` aktuell.
  2. Test → Device: „iPhone 7“ (oder ein anderes Telefon) wählen, dann Play.
  3. Im Spielstand-Menü einen neuen Spielstand anlegen (Solo); in dem Moment eine Stoppuhr starten.
  4. Das Tutorial den Hinweisen nach spielen: einen Starter-Baum aus dem Abladeplatz tragen und aufstellen, den wartenden ersten Kunden an der Kasse bedienen, dann am Computer im Lot Manager Bäume bestellen. Stoppen, wenn der Hinweis verschwindet (Tutorial fertig).
  5. Im Chat schreiben: „PC-12: <Minuten:Sekunden>“ (z. B. „PC-12: 2:40“), dazu, falls etwas hakte, einen Satz. Den Test-Spielstand danach löschen.
  6. Play beenden und Test → Device wieder auf kein Gerät (Desktop) stellen (PC-22).
- Prüfen: der Owner hat im Chat „PC-12: <Zeit>“ geschrieben, oder PROGRESS.md enthält die Owner-Zeit für Zeile 14.
- Blockiert: 14 CM2-49 (über CM2-49T)
- Danach: CM2-49T (docs only, braucht kein Studio; direkt nach dem Studio-Batch)
- WIP-Branch: none
- Seit: 2026-11-26, hasseln

### PC-25 Bildbogen 4 mit ChatGPT machen: Symbole der Einräum-Leiste (CM2-PLACEICONS)
- Status: offen
- Art: sonstiges
- Problem: Die Symbole auf Drehen, Reihe, Zurück, Fertig und Platzieren in der Einräum-Leiste („Placing …“) sehen schlecht aus (Owner 2026-12-02, DECISION_LOG „HUD at half size“); die illustrierten Bilder macht nur der Owner mit ChatGPT, wie die Bögen 1-3.
- Deine Schritte:
  1. Den ChatGPT-Chat öffnen, in dem du die Bildbögen 1-3 gemacht hast (gleicher Stil). Gibt es ihn nicht mehr: einen neuen Chat öffnen und zuerst den Stil-Prompt aus `docs/UI_ICON_BRIEF.md` schicken.
  2. Die 6 Prompts aus `docs/UI_ICON_BRIEF.md`, Abschnitt „Batch 4“, als einen Bogen erstellen lassen: 3×2-Raster in Tabellenreihenfolge (Zeile für Zeile), transparenter Hintergrund, kein Text.
  3. Den Bogen als PNG unter `C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market\assets\ui\raw\icon_sheet_4.png` speichern.
  4. Im Chat schreiben: „PC-25 erledigt“. Nichts hochladen, nichts committen; das machen die Agenten.
- Prüfen: `assets/ui/raw/icon_sheet_4.png` existiert, oder der Owner hat im Chat „PC-25 erledigt“ geschrieben.
- Blockiert: CM2-PLACEICONS
- Danach: CM2-PLACEICONS (nach CM2-PLACEBAR und CM2-RC8; kein RC8-Blocker, kommt ins erste Release danach)
- WIP-Branch: none
- Seit: 2026-12-02, hasseln (Owner-Feedback)

### PC-14 Telefon-Gerät und deutsche Sprache im Studio-Emulator wählen, wenn der Chat danach fragt (CM2-SUPP, CM2-UIP)
- Status: offen
- Art: studio
- Problem: Das Roblox-Studio-MCP kann weder den Geräte-Emulator noch die Test-Sprache umstellen; deshalb sind die Telefon-Ablesungen bei 666x374 (Lieferanten-Panel, Adventskalender, Event-Shop, Namensschild, „#n“-Schild, dazu die Telefon-Schritte in „Studio-Test ausstehend“, z. B. CM2-SPAWNb J7, CM2-KID3 T4, CM2-OFFERPOP O6, CM2-UIREF-LM Schritt 4, CM2-UIREF-HUD (2)) und die Ablesung mit deutscher Roblox-Sprache (CM2-43) BLOCKED; 18a, 18a1, 19, 20 und 22 bleiben offen. Knöpfe drückt der Playtester selbst (`StudioUiHook`). Weil die Desktop-Ablesungen (PC-22) zuerst laufen, stellst du das Gerät erst um, wenn der Chat es meldet.
- Deine Schritte:
  1. Während des nächsten Laufs am PC bleiben (Studio offen, genau ein Rojo verbunden, Port 34872) und im Chat „PC-14 bereit“ schreiben.
  2. Wenn der Chat „PC-14 Telefon“ meldet (nach dem Studio-Batch, vor CM2-SUPP): Test → Device ein Telefon mit etwa 666x374 wählen (z. B. „iPhone 7“ quer oder ein eigenes Gerät 666x374); Test → Player (Player Emulator): „Enable Test Profile“ an, Locale „Deutsch (de-de)“. Dann im Chat „PC-14 Telefon gesetzt“ schreiben.
  3. Wenn der Chat „CM2-UIP Tablet“ meldet: Test → Device auf ein Tablet (z. B. „iPad“) umstellen. Bist du dann nicht am PC, wird nur der Tablet-Teil BLOCKED und kommt in einen neuen PC-Eintrag.
  4. Wenn der Chat „PC-14 Desktop“ meldet: Device wieder auf kein Gerät stellen und den Player Emulator ausschalten.
  5. Studio die ganze Zeit maximiert und sichtbar lassen.
- Prüfen: zu Laufbeginn hat der Owner „PC-14 bereit“ geschrieben; vor CM2-SUPP liest der Playtester in Play die Client-`workspace.CurrentCamera.ViewportSize` ≈ 666x374 (oder die Größe des gewählten Telefons) und `LocalizationService.RobloxLocaleId` beginnt mit „de“, und schreibt beides in PROGRESS.md.
- Blockiert: 18a4 CM2-SUPP (und darüber die Haken von 18a, 18a1, 19, 20, 22), 22a4 CM2-UIP (und darüber die Haken von 22a3, 22a und CM2-VIBE4), die Telefon-Schritte in „Studio-Test ausstehend“
- Danach: 18a4 CM2-SUPP (nach CM2-49T, mit den Telefon-Schritten des Batches); 22a4 CM2-UIP direkt nach CM2-RC9 (22a3d CM2-UI3H ist in CM2-UIHALF aufgegangen)
- WIP-Branch: none
- Seit: 2026-11-27, hasseln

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
- Danach: CM2-ARTREF (nicht launch-kritisch: Gate C, nach CM2-G18 (über CM2-G18S) und CM2-44; CM2-13D ist erledigt). Alle 41 Modelle sind schon importiert (N5); eine Abweichung, die ARTREF findet, wird eine MODEL-Nacharbeit mit erneutem Upload (Planner 2026-11-24).
- WIP-Branch: none
- Seit: 2026-11-22, hasseln (Owner-Gespräch)

### PC-20 Place in Studio speichern, nachdem der Playtester die CC0-Vorlagen gelöscht hat (CM2-44)
- Status: offen
- Art: studio
- Problem: CM2-44 entfernt alle CC0-Modelle. Die CC0-Vorlagen liegen nur im Studio-Place unter `ReplicatedStorage.ArtAssets` (sie überstehen Rojo-Syncs wegen `$ignoreUnknownInstances`); der Playtester löscht sie in Schritt P1 von `docs/plans/CM2-44.md`. Ohne Speichern des Places in Studio kommen sie beim nächsten Öffnen zurück. CM2-44 ist noch offen (Gate C); dieser Eintrag lässt sich erst in dem Lauf erledigen, der CM2-44 macht, und hasseln überspringt CM2-44 deswegen nicht.
- Deine Schritte:
  1. Warten, bis der Chat meldet, dass CM2-44 Schritt P1 (Löschen der CC0-Vorlagen in `ArtAssets`) erledigt ist.
  2. In Roblox Studio den Projekt-Place speichern (Datei → Speichern bzw. Strg+S). Nur speichern, nicht veröffentlichen.
  3. Im Chat schreiben: „PC-20 erledigt“.
- Prüfen: der Owner hat im Chat „PC-20 erledigt“ geschrieben, oder nach erneutem Öffnen des Places enthält `ReplicatedStorage.ArtAssets` keine der in `docs/plans/CM2-44.md` P1 genannten CC0-Vorlagen.
- Blockiert: CM2-44 (nur das Fortbestehen von P1 im Place)
- Danach: CM2-44 nachprüfen (P1 nach erneutem Öffnen); sonst keine
- WIP-Branch: none
- Seit: 2026-12-01, hasseln

#### Erledigt

- PC-15 (Entscheidung, wie das Telefon-HUD unter die Flächen-Grenze kommt) ist erledigt 2026-12-02: der Owner will Kacheln und Pills auf etwa halber Größe auf allen Geräten (DECISION_LOG „HUD at half size“); die 20-%-Grenze bleibt und wird durch das Verkleinern erreicht, ohne Option 1-3. 22a3d CM2-UI3H geht in CM2-UIHALF auf.

- PC-23 (Rojo-Plugin im Projekt-Place wirklich syncen lassen, nur EIN Rojo) ist erledigt 2026-12-02: geprüft, dass die Studio-Source von `CompanyStateService` 60717 B hat (= Datei auf der Platte) und unter `ServerStorage.UnitTest.Playtest.Steps` genau ein `Onboarding` und genau ein `SaveSummary` liegen. Weiter mit CM2-SLIM (fällig), dann CM2-ONB3 (d) (Studio-Volllauf, dann `only={"85"}` zweimal).

- PC-21 (Studio mit dem Projekt-Place öffnen und Rojo verbinden) erledigt 2026-12-01; Text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`.

- PC-18 (eigene Icons mit dem Bildtool) erledigt 2026-12-01 (Bilder in `assets/ui/raw/`; `title_banner.png` wird nicht verwendet); Text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`.

- PC-19 (UI-Entwurf freigeben) ist erledigt 2026-12-01 (HTML-Entwurf `docs/ui-mockup/` freigegeben, DECISION_LOG "UI v3 HTML mockup approved"); Text: `docs/archive/BACKLOG_DONE_2026-11-30_to_2026-12-01.md`.

- PC-2 bis PC-11, PC-13, PC-16 und PC-17 sind erledigt, gestrichen oder obsolet (2026-11-22 bis 2026-11-28). Texte: `docs/archive/BACKLOG_DONE_2026-11-22_to_2026-11-29.md` und ältere Archive.

## Studio-Test ausstehend
Queue of tasks whose Studio playtest is deferred to the next batch run (skill `cm2-task`, step 3). The reviewer adds entries and removes each one after its batch steps pass. Every open reading below is an Accept item of 18a4 CM2-SUPP or 22a4 CM2-UIP; the desktop readings of all entries passed 2026-11-27 (PROGRESS "CM2-SUPC", "CM2-43", "CM2-UI1"). PASS evidence of the entries up to 2026-12-02: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md` (CM2-SLIM run 13) and PROGRESS; below only what is open. **Next run (planner 2026-12-02):** this batch runs right after CM2-ONB3 (d) and CM2-G18S as the run's one full run (hasseln step 7.0 pulled forward); desktop readings need PC-22 (a real Play viewport; the client read 1x1 so far); the phone steps run with CM2-SUPP once PC-14 sets the phone. "Skins timed out" below = `skins` ready 0/N, every piece `TimedOut` (Studio asset-load timeout); the fallback looks were intact.

- **CM2-UIHALF** (plan `docs/plans/CM2-UIHALF.md`, ticked; Studio smoke 13/13 PASS, the rest BLOCKED by PC-22, Play viewport 1x1): desktop 1568x730 and 1024x710 (`AbsoluteSize` +-2 px): `HudRailUI/Rail` 146x224 with Advent and Event live, 146x144 without; each square tile 64x72, `GamepassButton` 134x52; `ChristmasMarketUI/Hud` 160x153; `ActionTiles/LayoutTile` 64x64 with `KeyCap` 22x22 visible; each `Rail/TapAreas/<Name>Tap` equals its tile; `probe ""` 0 H4b violations; screenshot; `press HudRailUI/Rail/TapAreas/ShopButtonTap` opens `ShopUI/ShopPanel` (close it); `press HudRailUI/ActionTiles/TapAreas/LayoutTileTap` with `HasTrees` true opens `StockingUI`; tutorial arrow on `LayoutTile` at step Stock. Phones 844x390 and 667x317 (PC-14, for 22a4 CM2-UIP and ticks 22a3): column 92x122 (frame 104x134), tiles 44x34 and 92x32, `Hud` 128x95, `LayoutTile` 44x33, no `KeyCap`, `probe ""` 0, screenshots.
- **CM2-ONB3B** (plan, ticked): Stock trail on the arriving bay or a bay with trees while `HasTrees` is false (needs a hook or delay that keeps an order in transit; `Invoke("trail","")` `enabled` true, target `Bay_n`, `worldArrow` true) incl. respawn in that state; `SoundService.Effects.Cash` exists and the first sale plays it (after CM2-G18S); desktop screenshots of trail and burst (PC-22); phone readings (PC-14).
- **CM2-G18** (plan `docs/plans/CM2-G18.md`, code committed, NOT ticked; `SoundIds = {}` until CM2-G18S): playtest steps 1-8 of the plan (step 6 Notice/Cash only once `SoundIds` is filled; step 8 `runPlaytest {mode="full"}` 0 FAIL); source check first: `MusicSettings.Source` byte count, `PlayerSettingsService.Source` contains `SetEffectsVolume`. Runs after CM2-G18S, in the batch.
- **CM2-SPAWNb** (plan with A1, A2, ticked): J7 on phone 666x374 (PC-14). BLOCKED by the plan -> JoinFlow_Test + CM2-RC8: `JoinSaveId`, `PlotPickSaveId`, teleport, two clients, "server full".
- **CM2-KID3** (plan, ticked): T4 phone 666x374 (T1 toast with `ErrorBadge`, T3 Advent locked-door line, `probe ""` 0 with toast and Advent open; PC-14). BLOCKED (no hook reaches the state): quest panel, event shop and shop error lines (`shopErrorUnavailable`/`shopErrorBusy`), stocking reason line with `ErrorBadge` (`handsFull`/`errorText`), T2 no-trees half. Needs a studio-only hook (e.g. `ui.forceStatus {panel, text, isError}`, `stocking.forceReason`, empty all bays); then per caller `badge right edge <= label left + PaddingLeft.Offset`, first letter visible.
- **CM2-KID3b** (no plan, ticked): "Claim day N" not reached; phone 666x374 (PC-14).
- **CM2-KID3c** (plan, ticked): team rows with a co-op save (`teamSeats`, `teamCodeHint`, remove/leave confirm); error lines `saveError*` (no hook); phone 666x374 of all changed screens (PC-14).
- **CM2-PLAQUE** (plan, ticked): `probe` with the plaque on finder, Music, Team, save picker (and delete confirm), friend code pad, Stocking bar header, Break area header (no opener in solo Play); 1920x1080, 1024x710 and phone 666x374 of all windows (PC-14).
- **CM2-UIREF-LM** (plan, ticked): step 4 phone 844x390 (icon-only 52 px tiles, window about 98 %, `probe` 0, screenshot; PC-14).
- **CM2-UIREF-LMb** (plan, ticked): `RecentOrder1` FAIL-layout (`Visible=false` in the stacked layout) and the order column in the desktop layout (PC-22); phone 844x390 and 667x317 (`probe` 0, screenshot, `InfoText` and bottom bar fit; PC-14).
- **CM2-UIREF-LMc** (no plan, ticked): states `noFreeBay`, `notEnoughBays`, `supplierOutOfStock`, `recommendNothing`, `recentOrderPreparing` not reached; every reading in the desktop layout (PC-22) and on 844x390 / 667x317 (InfoText, order column and recommend band fit, `probe ""` 0; PC-14).
- **CM2-UIREF-HUD** (plan with A1-A7, ticked): (1) desktop 1564x730 and 1024x710 geometry (boxes = test row +-2 px, Layout tile centred, toast and tutorial bar clear of column and pills; PC-22); (2) phone 844x390 and 667x317 (boxes = #p3 row +-2 px, no KeyCap, `probe ""` 0, screenshot; HUD share 22.7 % on 667x317, 14.6 % on 844x390, rail8 column 232 px taller than the space above the thumbstick reserve -> CM2-UIHALF (PC-15 resolved 2026-12-02); PC-14, PC-22); (3) the L key; (4) tutorial arrow on the Layout tile at step Stock.
- **CM2-SAVESTAT** (plan, ticked): desktop and phone 844x390 screenshots of the save panel, `probe ""` 0 (card line fits with day up to 5 digits, cash up to $1,000,000,000,000, German text; PC-22); profile version v2 read from the DataStore.
- **CM2-PRICEFIT** (no plan, ticked): desktop layout: `AutoPricing` capped at 324 px by `ColumnLimit`, `probe ""` 0 on Pricing, species cards unchanged (PC-22).
- **CM2-UIREF-ICONS3** (plan, ticked; skins timed out 0/120, PC-22): `skins` 120/120; plan steps 2-5 (each `Staff_<role>.Name` icon = its staff art, `Name` 20 high; each `Price_<id>.Sentiment` icon = mood art of the server sentiment, 16 px, size 304x18; 24 `Door_<n>` `CornerArt` 16 px at (2, 2), Door_6/Door_24 `art_advent_special`, text and size unchanged); desktop and phone screenshots of Employees, Pricing, Advent (door art never covers the door text).
- **CM2-UIREF-ICONS2** (plan, ticked; skins timed out 0/102, PC-22): `skins` 102/102; art readings (Trash `ArtImage` `art_btn_trash`, Rename `art_btn_rename`, size tabs `art_team_1`..`_4`, taken-plot `ErrorBadge` `art_status_no`, corner close `Skin.Image` `art_btn_x` Stretch with no `Icon` and hidden text, quest claim icons = `questStatusIcon`, species pictures, High `Demand` `art_icon_hot` Rotation 0, refresh pill `art_icon_timer`, `OrderTitle` `art_icon_order`); desktop and phone screenshots of save panel, quests, Supplier tab, Team panel; `probe ""` 0 with plaque problems 0 once the art loads.
- **CM2-UIREF-ICONSb** (plan, ticked; skins timed out 0/84, PC-22): `skins` 84/84; plan steps 2-4 (FrameSkin `art_window_frame` SliceCenter 84,84,380,396; Primary `art_btn_gold`; Garland TileSize X = 256*h/27; SnowCap `SnowMid` only; selected tab `art_tab_gold`; plaque `art_title_plaque`; title icon `art_barn`; save card `art_card_small`; `listPanel` refuses while Playing); `plaqueChecked` > 0 with 0 plaque problems on the open Lot Manager; desktop and phone screenshots of HUD, shop, Lot Manager, save panel.
- **CM2-UIREF-ICONS** (plan, ticked; skins timed out 0/70, PC-22): step 1 `skins` 70/70; step 2 HUD `ShopButton`/`QuestsButton`/`GamepassButton` icon = `art_tile_shop`/`_quests`/`_gamepass`, `ImageColor3` white, `Back.Visible` false, Cash/Reputation pills `art_icon_*`, `LayoutTile` `art_tile_layout`; step 3 `openmanager ""` Supplier, Pricing, Employees, Land tab icons = `art_tab_*`; step 4 save card `Emblem` = `art_emblem_save`; step 5 plot picker `Prev`/`Next` `ArtImage` = `art_arrow_left`/`_right`, text hidden; step 6 desktop and phone screenshots of HUD, Lot Manager, save panel, `probe ""` 0.
- **CM2-HQART1, CM2-HQART2, CM2-HQART3, CM2-HQART4** (plans `docs/plans/CM2-HQART<n>.md`; art lane, ticked; Studio not run): per tier (1 `SalesTent`, 2 `TimberPavilion`, 3 `AlpineHut`, 4 `MountainChalet`, all v4) on a lot: screenshot from the road; TEST_PLAN steps 21, 58, 59, 66 for that tier PASS; computer prompt reachable as before (radio prompt once CM2-RADIO1 exists).
- **CM2-13D** (plan, art lane, ticked): Hut and Chalet: `Computer` attachment <= 1.5 studs above the desk-top part (BLOCKED: no desk-top part name); footprint of all 4 tiers (local values: Tent 1.20, 3.60, 4.30; Pavilion 1.50, 3.80, 5.90; Hut 1.20, 4.40, 4.70; Chalet 1.50, 3.20, 5.70).
- **CM2-OFFERPOP** (plan, ticked): O6 phone 666x374 (popup shown, `probe "OfferUI"` and `probe ""` 0, Close 44x44 in the panel; override attributes `StudioIntervalSeconds`/`StudioShowSeconds` on `OfferUI`; PC-14, UIP); O5 purchase dialog not seen (state `Prompted` only).
- **CM2-VIBE1** (plan; 0d, ticked): in a place built with `rojo build` (or after restarting `rojo serve`; serve did not apply the Lighting children CM2Atmosphere, CM2ColorCorrection, CM2Bloom, CM2SunRays and Brightness 2.2): client Lighting at ClockTime 14 and 22 equals the Day and Night tables, `NightLight` on at night, `SnowEmitter.Snow.Rate` 60, step 61 PASS, `probe` 0; `Technology` = Future (if serve shows another value, record it and read the built place); quality 1-3 BLOCKED (MCP cannot set quality).
- **CM2-RC4 residual** (RC `a8c8ef3`): snow quality 1-3 stopping the snow (MCP cannot set quality), ORD save switch clearing the rows, phone looks and readings of snow and recent orders -> UIP.
- **CM2-UICLIP** (plan; 0b, ticked): desktop `probe` 0 on PlotPicker (no hook route; add one or open it through the teleport flow).
- **CM2-SUP** (plan; 18a): phone 666x374 readings → SUPP (b).
- **CM2-TUTHOOK** (18a2, ticked): tutorial target moves `AddRecommended` → `OrderTrees` after `resetTutorial`, on a fresh save → SUPP (c).
- **CM2-A1** (plan; 19): phone readings → SUPP (d).
- **CM2-45** (plan; 20): phone readings → SUPP (e).
- **CM2-GATEW** (plan `docs/archive/plans/CM2-GATEW.md`, ticked): name board readable from the road at phone size → SUPP (f).
- **CM2-14W** (plan `docs/archive/plans/CM2-14W.md`, ticked): 6-plot facing and the `#n` label at phone size → SUPP (f).
- **CM2-VIBE5 B1, B2, B3** (plan; ticked; steps 21, 56, 64 PASS 2026-11-30 and 2026-12-01): screenshot from the road: green firs with white tips, no gap between tiers (BLOCKED).
- **CM2-43** (no plan; 22): German Roblox locale reads English, the "+ N more" cart line → SUPP (h).
- **CM2-UI1** (plan `docs/archive/plans/CM2-UI1.md`; 22a1, ticked): phone and tablet → UIP.
- **CM2-UI3M** (plan; 22a3c, ticked): phone readings of the Lot Manager → UIP.
- **CM2-UI3D** (plan `docs/archive/plans/CM2-UI3D.md`; 22a3b, ticked): phone readings and the overlap rule (no H4b probe in the runner) → UIP.
- **CM2-RAILSKIN** (plan; ticked; desktop `probe "HudRailUI"` 0, 666x374 0 since CM2-KID2): label fit of the Advent and Event rail buttons (hidden so far: AdventPhase=Before, no event); 1024x710 and phone 667x317 with `probe "HudRailUI"` 0 and no clipped label -> UIP.
- **CM2-UIPOLISH** (plan; ticked; desktop and 666x374 `probe ""` 0): with `DailyClaimable` or the advent card due, open and close a window: `MiniDaily` / `MiniAdvent` stay visible, no "attempt to call a nil value"; Closed and Paused pill (Muted and Gold fill, OpenDot hidden); 1024x710 and phone 667x317 with `probe ""` 0, rail cap x = tile x on phones -> UIP. "MemoryStoreService InternalError HashMap.Update CM2_SaveServers_v1_Studio" in Studio is noise.

## How to work
- Pick the next task from `docs/BACKLOG_INDEX.md` (column `#` = pick order) and read only its entry here (grep by ID). Work in dependency order ("Rules for the order"); a task ends with implementation, tests, a PROGRESS entry, the commit SHA and reviewer evidence, never on code generation alone.
- **Index rule (CM2-BLIDX):** every agent that ticks a task, files one, or changes its status, depends or PC entry updates the task's row in `docs/BACKLOG_INDEX.md` in the same commit (a ticked task's row is removed, the rows after it are renumbered); a change to "Studio-Test ausstehend" also updates the index queue line. The reviewer checks it before committing. Each open task has exactly one open-checkbox entry here and one index row.
- CM2-01..CM2-50 are **planning IDs**; `(#n)` is the GitHub issue `https://github.com/Valentindghjg/Christmas-market2/issues/n` (CM2-01..19 → #1–#19, CM2-20..50 → #21–#51; the P0–P5 mapping: `docs/archive/BACKLOG_DONE_2026-11-29.md`). The owner closes an issue when the line that covers it is done. Publication and paid actions require explicit owner approval.
- Old follow-up IDs (2026-11-21 review) and the lines that cover them: CM2-R2 → closes with CM2-44; R4 → 32; G8 → 26; G9 → 27a, 27b; G13 → 27; G17 → 36; G18 → 21.
- **Repo hygiene:** `.claude/settings.local.json` exists, is not git-ignored and must never be committed; stage files by name, never `git add -A` or `git add .`.

## Recurring task: CM2-SLIM repo hygiene (owner decision 2026-11-24)
One `cm2-task` per run, ID `CM2-SLIM` plus its date. **Tier S**: no planner; `implementer` (Sonnet medium) works from the plan below; `reviewer` puts `(CM2-SLIM)` in every commit subject (the due check finds the last run by it). Old wording of this section: archive (CM2-SLIM4).

**Due** (hasseln step 2 checks it before picking a task; by hand: `cm2-task CM2-SLIM`) when any holds: no commit subject has `CM2-SLIM` yet; 8 or more `feat`/`fix` commits since the last one (`git log --oneline <last SLIM sha>..HEAD | grep -cE "^[0-9a-f]+ (feat|fix)"`); `docs/CLAUDE_BACKLOG.md` or `docs/DECISION_LOG.md` over 80 KB, or `CLAUDE.md` over 16 KB; the next task is CM2-47 (QA) or CM2-48 (release candidate); or the open tasks and the index rows differ in number (`grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md` vs `grep -cE '^\| [0-9]+ \|' docs/BACKLOG_INDEX.md`; that run rebuilds the index rows from the backlog entries).

**Plan:** Goal, Method, Find, Fix, File-do-not-fix and Accept stand unchanged in the standing plan `docs/plans/CM2-SLIM.md` (tier S; moved by CM2-SLIM4b); each run passes that path to `implementer`. Open entries of tasks that start after CM2-RC9 live in `docs/BACKLOG_LATER.md` (run 13; stubs stay here); the method for it: the plan's Amendment 1.

Runs: 2026-11-25 (first run); 2026-11-26 (run 2, 5c3a7ef, 8c08663); 2026-11-27 (run 3, a3c0ba5, 919bb1e); 2026-11-28 (run 4, 88c5151, 701cc4c); 2026-11-28 (run 5, be07834, 9e6686e, e219f3e); 2026-11-28 (run 6, f6e2bfc, dff3698, 96b831d); 2026-11-29 (run 7, inside CM2-CLEAN1); 2026-11-30 (run 8, 3d787d2 and the commit adding this line); 2026-12-01 (run 9, commits tagged CM2-SLIM); 2026-12-01 (run 10, commits tagged CM2-SLIM); 2026-12-01 (run 11, commits tagged CM2-SLIM); 2026-12-02 (run 12, commits tagged CM2-SLIM); 2026-12-02 (run 13, commits tagged CM2-SLIM; planner Amendment 1). Follow-ups CM2-SLIM1..10 and SLIM4b are done (archives); the splits 25a–25c come after launch.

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
0f. **Kid-simple UI** (owner 2026-11-30, highest priority): **done 2026-12-02** (ONB1, KID1–KID3c, SPAWNa–SPAWNc, PLAQUE, UIREF-LM, LMb, HUD, SAVESTAT, UIREF-ICONS, BROWSE; the full order text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`); all of it goes into CM2-RC8. Its Studio leftovers wait in "Studio-Test ausstehend"; left beside it: CM2-LMTABS (after RC9) and CM2-KID2b (not in the order).
0e. **Cleanup, then first-session onboarding** (owner 2026-11-29; after 0f, ahead of every other open item below): CLEAN1 (done) → CLEAN2 (done) → **CM2-BLIDX** (done) and **CM2-CHECK** (both pulled forward by the owner 2026-11-29, ahead of the ONB1 commit) → **CM2-ONB1** → ONB2 (merged into CM2-SPAWN, 0f) → ONB3 → ONB3B → **CM2-UIHALF** → **CM2-PLACEBAR** (owner 2026-12-02) → ONB6 → **CM2-STORM** (owner addendum 3; aims at RC8) → **CM2-RC8** (target: live before the ad campaign, Fri 2026-12-04 21:00 CET) → ONB4 → ONB5 → ONB7. What misses the RC8 date ships in a later update. Status 2026-12-02: ONB3 done (code and (d) Studio PASS); ONB3B done (code 034f77f, Studio PASS with three readings queued).
0g. **Tree netting machine** (owner 2026-11-30, target before the 2nd Advent 2026-12-06; after 0f and 0e by priority, but picked right after CM2-RC8 and before ONB4 because it has a date and ONB4/5/7 do not, planner cut, DECISION_LOG "tree netting machine"): **CM2-NET1** → **CM2-NET2** → **CM2-NET3** → **CM2-NET4** → **CM2-PEDS** (owner addendum 3) → **CM2-RC9** (target Sat 2026-12-05; at least NET1 + NET2). Not in RC8.
0h. **20 decorations and the hot chocolate machine** (owner 2026-11-30, DECISION_LOG "20 decorations and a hot chocolate vending machine"; after 0g because RC9 has a date, before ONB4/ONB5/ONB7 as the owner asked; ships in the first release candidate after it is done): **CM2-DECO1** → **CM2-DECO3** → **CM2-DECO2a** → **DECO2b** → **DECO2c** → **CM2-COCOA1** → **CM2-DECO2d** → **CM2-DECO4a** → **DECO4b** → **CM2-RADIO1** (owner 2026-11-30, HQ radio; CM2-RADIO2 merged into 0i, planner 2026-12-01).
0i. **HQ art upgrade** (owner 2026-12-01, DECISION_LOG "HQ art upgrade, modeler on high effort"; runs in the parallel art lane beside the code lane and never blocks RC8/RC9): code lane **CM2-HQART0** (tiny, tools only, picked right after CM2-SPAWNc) unblocks the art lane: **CM2-HQART4** → **CM2-HQART3** → **CM2-HQART2** → **CM2-HQART1**; code lane **CM2-HQFX** (chimney smoke, warm light) right after CM2-RC9. Ships in the first release candidate after each task is done.
1. **PC follow-ups** (planner refresh 2026-12-02; order: the header "Next run"): CM2-SLIM (done) → CM2-ONB3 (d) (done) → 21b CM2-G18S → Studio batch → CM2-49T → 18a4 CM2-SUPP (ticks 18a, 18a1, 19, 20, 22) → 0e from ONB3B (with UIHALF and PLACEBAR) to CM2-RC8, then CM2-PLACEICONS (PC-25), and 0g to CM2-RC9 → 22a4 CM2-UIP (CM2-UIHALF ticks 22a3d and 22a3) (needs PC-14; ticks 22a and CM2-VIBE4) → any M fix task filed for a FAIL in these tasks (placed right after the failing line). The friends test (line 15) stays optional.
2. Then **Gate C** (N6), from 21 CM2-G18 (ticked by 21b CM2-G18S, which runs earlier under item 1); CM2-35a not before RC8 is published (dispatcher hold 2026-12-02).
- **Cut line (applied):** CM2-50a listed CM2-49T, CM2-SUPP, CM2-UI3H and CM2-UIP as "out of 1st Advent launch"; they come as post-launch updates. RC8 cut: what is not done by Thu 2026-12-03 ships after the ad.

**Launch item 0f: kid-simple UI (owner 2026-11-30, PRODUCT_SPEC top bullet "Kid-simple UI", DECISION_LOG "kid-simple UI")**: order above. Rules 1–7 (pictures before words; label ≤ 3 words, hint ≤ 6, error ≤ 8; one thing at a time; start in ≤ 2 taps; HUD cash + day/time + one goal, rail Shop/Quests/events, Lot Manager and settings at the HQ computer (owner 2026-11-30); tree rows picture + price + −/+; toasts ≤ 5 words; en + de keys with a text-length check) are in the PRODUCT_SPEC bullet. Rules for all KID tasks: server authority unchanged; player text only through `Localization.lua` keys, shortened in place; UI through `UiTheme`/`UiKit` in the VIBE4 style with our own code-drawn icons; no feature removed, only moved behind a tap (owner exception: Hide HUD removed 2026-11-30); Studio at once (KID1 touches saves and world wiring; KID2 and KID3 are the visible launch change); every Accept includes Studio screenshots or UI readings at desktop and phone size, the UI probe (`probe`/ui_scan) 0 and `lune run tools/check.luau` PASS. The planner may raise a tier or split a task.
- [x] CM2-KID1 Start in two taps, done 2026-11-30, see `docs/archive/BACKLOG_DONE_2026-11-30_to_2026-12-01.md`
- [x] CM2-KID2 HUD, rail, status sign and lot computer, done 2026-11-30 (febb886; checks 2024f00), see `docs/archive/BACKLOG_DONE_2026-11-30_to_2026-12-01.md`
- [x] CM2-KID3 Panels and text diet, done 2026-12-01 (78c4cd3), see `docs/archive/BACKLOG_DONE_2026-12-01.md`
- [x] CM2-KID3b Shop, quest, Advent and Event panel texts, done 2026-12-01 (37ce848), see `docs/archive/BACKLOG_DONE_2026-12-01.md`
- [x] CM2-KID3c Save, team, finder and teleport texts, done 2026-12-01 (4520a73), see `docs/archive/BACKLOG_DONE_2026-12-01.md`
- [x] CM2-OFFERPOP Rotating Robux offer popup, done 2026-12-01 (6cd4d38), see `docs/archive/BACKLOG_DONE_2026-12-01.md`
- [ ] **CM2-KID2b Server gate: supplier actions only at the lot computer** · L · Depends: KID2. Full entry: `docs/BACKLOG_LATER.md`.
- [x] CM2-SPAWNa Join from the air, server: lot hold, save start, entrance spawn, done 2026-12-01 (7d49135), see `docs/archive/BACKLOG_DONE_2026-12-01.md`
- [x] CM2-SPAWNb Join from the air, client: lot picker, save panel, switch on, done 2026-12-01 (d8a540a), see `docs/archive/BACKLOG_DONE_2026-12-01.md`
- [x] CM2-SPAWNbF Fix the CM2-SPAWNbT Studio FAILs, done 2026-12-01 (401da0c), see `docs/archive/BACKLOG_DONE_2026-12-01.md`
- [x] CM2-SPAWNbT Studio run of the join from the air, done 2026-12-01 (5ca8053 (run 1 FAIL; fixed by 401da0c)), see `docs/archive/BACKLOG_DONE_2026-12-01.md`
- [x] CM2-SPAWNc Join flow: no dead ends in a save panel without a hold, done 2026-12-01 (plan `docs/archive/plans/CM2-SPAWNc.md`), see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-PLAQUE Window titles overflow their plaque on desktop, done 2026-12-01 (plan `docs/plans/CM2-PLAQUE.md`), see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-UIREF-LM Lot Manager in the reference structure: window shell, done 2026-12-01 (commit `0e5765c`), see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-UIREF-LMb Lot Manager in the reference structure: Tree Supplier centre, done 2026-12-01 (`40da77e`), see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-UIOPEN Studio hook that opens the Lot Manager, done 2026-12-01 (commit `061b316`, plan `docs/archive/plans/CM2-UIOPEN.md`), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM12.md`
- [x] CM2-UIREF-LMc Supplier texts: the remaining deferred keys, done 2026-12-01, see git history
- [ ] **CM2-LMTABS Catalog and Analytics tiles in the Lot Manager** · M · Depends: UIREF-LMb. Full entry: `docs/BACKLOG_LATER.md`.
- [x] CM2-UIREF-HUD HUD in the reference structure, done 2026-12-02 (plan `docs/plans/CM2-UIREF-HUD.md` with Amendment A1-A7; Decorate [B] tile moved to CM2-DECO3 (f); desktop and phone readings in "Studio-Test ausstehend"), see git history
- [x] CM2-SAVESTAT Save cards show day, cash and rating, done 2026-12-02 (plan `docs/plans/CM2-SAVESTAT.md`; profile schema 1 → 2 with idempotent migration, summaries written by `flushSummaries`; no region, PRODUCT_SPEC "No region field"; layout readings in "Studio-Test ausstehend"), see git history
- [x] CM2-UIREF-ICONS Our own illustrated icons, batch 1, done 2026-12-02 (commit `f34bcb3`, plan `docs/plans/CM2-UIREF-ICONS.md`), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM12.md`
- [x] CM2-UIREF-ICONSb Illustrated UI skins replace the v2 Figma skins, done 2026-12-02 (commit `9b4a943`, plan `docs/plans/CM2-UIREF-ICONSb.md`), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM12.md`
- [x] CM2-UIREF-ICONS2 Illustrated icons, batch 2, done 2026-12-02 (commit `338e21f`, plan `docs/plans/CM2-UIREF-ICONS2.md`), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM12.md`
- [x] CM2-UIREF-ICONS3 Illustrated icons, batch 3, done 2026-12-02 (commit `40b309b`, plan `docs/plans/CM2-UIREF-ICONS3.md`), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM12.md`
- [x] CM2-PRICEFIT Pricing tab: AutoPricing stroke clipped by the page, done 2026-12-02 (commit `06446ca`, no plan), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM12.md`
- [x] CM2-KID2a Save picker title fit, closed 2026-12-01 without work (merged into CM2-PLAQUE; SPAWN no longer guarantees the plaque goes away)
- [x] CM2-BROWSE Customers stroll from tree to tree, done 2026-12-02 (plan `docs/plans/CM2-BROWSE.md`; Studio full run 85/85 incl. steps 83 and 84; `BrowseNettingZone` is a placeholder for CM2-NET1; desktop screenshots BLOCKED by PC-22), see git history

**Launch item 0e: cleanup, then first-session onboarding (owner 2026-11-29, DECISION_LOG "repo cleanup first, then first-session onboarding overhaul")**: order above. Ad campaign (owner, booked): Fri 2026-12-04 21:00 CET to Sun 2026-12-06 21:00 CET; ONB1, ONB3, ONB3B and ONB6 (ONB2 merged into CM2-SPAWN) aim to be in RC8 before it. Rules for all ONB tasks: server authority; rewards and grants idempotent and once per save or player; player text only through `Localization.lua` keys; UI through `UiTheme`/`UiKit` in the VIBE4 style; Studio per `cm2-task` (every ONB task touches saves, money, rewards or world wiring, so Studio runs at once); standard checks. The planner may raise a tier.
- [x] **CM2-CLEAN1 Repo cleanup**, done 2026-11-29 (62705d6, 2e31c8c, 8dad3fa), see archive `docs/archive/BACKLOG_DONE_2026-11-29.md`
- [x] **CM2-CLEAN2 Dead code and stale config sweep**, done 2026-11-29 (ef55fb0; Studio smoke queued), see archive
- [x] CM2-BLIDX Backlog index for hasseln, done 2026-11-29, see archive (open planner note there: move "Studio-Test ausstehend" into its own file)
- [x] CM2-CHECK One check command with a one-line result, done 2026-11-29, see archive
- [x] CM2-ONB1 Onboarding funnel analytics, done 2026-11-30 (3f6924f), see `docs/archive/BACKLOG_DONE_2026-11-30_to_2026-12-01.md`
- [x] CM2-ONB2 Aerial camera from join, closed 2026-11-30 without work (merged into CM2-SPAWN), see `docs/archive/BACKLOG_DONE_2026-11-30_to_2026-12-01.md`
- [x] **CM2-ONB3 Hands-on first session** (ideas 1, 2) · L (plan `docs/plans/CM2-ONB3.md`; save state, inventory, delivery; DONE 2026-12-02 (code 796745a, Amendment 1 e7865dc; (d) Studio PASS 2026-12-02 on `main` 934fef4: source byte check, unit runner 1019/1019 = headless 1023 - 4 headless-only checks, `runPlaytest` full 86/86 incl. 54, 55, 80, 85, `only={"85"}` twice 14/14; PROGRESS "CM2-ONB3 (d)") · Depends: SPAWNb (absorbed ONB2). Goal: the first minutes are doing, not waiting. Accept:
    - (a) A new save's first session starts with starter trees in the bay (count and species in `GameConfig`, set by the plan), granted once per save on the server, idempotent across rejoin and teammates.
    - (b) New tutorial order: carry a tree, place it, the waiting first customer buys it at the counter, then open the Lot Manager and order; `Tutorial.lua`, `CompanyTutorial.lua` and `Tutorial.client.lua` follow it; saves part-way through the old tutorial move to a valid step (versioned).
    - (c) A save's first delivery is instant and one customer already waits when the character arrives; later deliveries keep `GameConfig.DeliverySeconds` 30.
    - (d) Headless tests for the grant, the step move and the instant first delivery; Studio: fresh save from join to "tutorial done" PASS, a rejoin grants nothing twice.
    - Netting (0g, planner 2026-11-30): ONB3 does not cover it (it lands before CM2-NET1); NET1 adds a once-per-save hint at the machine instead of a tutorial step.
- [x] **CM2-ONB3B Ground trail and big first sale** (ideas 3, 4) · M (plan `docs/plans/CM2-ONB3B.md` with Amendment 1; client visuals, no grants; DONE 2026-12-02 (code 034f77f; headless 1026/1026, `ui_scan` 0 hits; Studio steps 1, 2a, 3, 4 PASS; 2b, the Cash sound and screenshots queued in "Studio-Test ausstehend"; PROGRESS "CM2-ONB3B")) · Depends: ONB3. Goal: the player always sees where to go and feels the first sale. Accept:
    - (a) A glowing ground trail (beam or footprints) runs from the character to the current tutorial target (bay, spot, counter, Lot Manager) and follows it; it ends with the tutorial; today's arrow and highlight stay.
    - (b) The first sale of a save plays a coin burst, a ka-ching sound (Roblox licensed library), a rolling cash counter and a short confetti or snow burst, once per save (the server flags the first sale).
    - (c) `probe` 0 on the HUD during both; Studio desktop PASS, phone readings PASS or queued per `cm2-task`.
- [x] **CM2-UIHALF HUD tiles and pills at about half size, all devices** (owner 2026-12-02, DECISION_LOG "HUD at half size"; absorbs 22a3d CM2-UI3H, PC-15 resolved; DONE 2026-12-02: plan `docs/plans/CM2-UIHALF.md`, headless 1029/1029, `ui_scan` 0 hits, Studio smoke 13/13 PASS, the size, press and probe readings and the phone readings queued in "Studio-Test ausstehend"; PROGRESS "CM2-UIHALF") · M (plan; client layout in `UiTheme`, `UiKit`, `UiController.client.lua`; no server change) · Depends: CM2-ONB3B (pick order; its uncommitted work touches the same files, so start only after it is committed). Goal: the HUD stops covering the world and catching stray touches on phones; aims at RC8. Baseline = today's `UiTheme.HudTiles` / `HudPills` numbers and the CM2-UIREF-HUD readings (desktop 1568x730: column ≈ 19 % width, 60 % height; pills ≈ 19 % width). Accept:
    - (a) Headless `UiTheme_Test`: at 1568x730, 1024x710 and 1920x1022 the tile column box (`tileColumnLayout`), the pill stack box (`hudLayout`) and each action tile (`actionTileLayout`) are each ≤ 55 % of the baseline width and height; at every `PHONES` size and 844x390 each box's area ≤ 55 % and each dimension ≤ 85 % of the baseline (planner ruling R1, DECISION_LOG 2026-12-02); every HUD text size ≥ 12 px.
    - (b) Hit areas: every tappable tile, action tile and pill has a hit area ≥ 44x44 px separate from its visual (`UiKit.hitArea` pattern); a pairwise test at all sizes in (a) finds no two hit areas overlapping and each inside the safe area.
    - (c) Phone (ex-UI3H (a)): at every `PHONES` size the always-visible HUD boxes (column, pills, action tiles) together ≤ 20 % of the screen area (limit unchanged) and each ≤ its CM2-UI3 baseline; on 667x317 the column fits above the thumbstick reserve.
    - (d) Badges and labels stay inside their tiles and pills (text fits, no truncation at the sizes in (a)); the toast row and tutorial bar stay clear of column and pills; the tutorial arrow still points at the Layout tile at step Stock; existing `ui_scan` check 0 hits.
    - (e) Studio desktop 1568x730 (PC-22 real viewport): the playtester reads `AbsoluteSize` of column, pill stack and action tiles (≤ 55 % of the CM2-UIREF-HUD readings), H4b probe 0 violations, screenshot; `runPlaytest {mode="smoke"}` PASS. Phone readings (844x390, 667x317) go to "Studio-Test ausstehend" for 22a4 CM2-UIP. Ticks 22a3d and then 22a3.
- [ ] **CM2-PLACEBAR Placement bar layout fixes** (owner 2026-12-02, DECISION_LOG "HUD at half size") · M (plan; client layout: `UiTheme.stockingBarLayout`, `StockingMode.client.lua`, `UiKit.headerBand` plaque) · Depends: CM2-UIHALF (pick order; same files). Goal: the "Placing <tree>" bar looks clean; aims at RC8. Accept:
    - (a) The title's TextBounds lie inside its header plaque at 1568x730, 1024x710, 844x390 and every `PHONES` size, also for the longest tree name in `GameConfig`; a long name shrinks or truncates inside the plaque, never past it (headless box test; Studio reads `TextBounds` against the plaque's `AbsoluteSize`).
    - (b) The reason line (e.g. "This bay is empty now." with its info icon) and the "<n> trees waiting" label intersect neither the bar's garland strip nor its top edge nor each other (headless box test at the same sizes).
    - (c) The "R" key cap does not intersect the Rotate icon box (headless box test); the icons stay inside their buttons.
    - (d) Studio desktop: H4b probe 0 clipped or overlapping elements in the bar, at a bay with trees and at an empty bay; screenshot; `runPlaytest {mode="smoke"}` PASS. Phone readings go to "Studio-Test ausstehend".
- [ ] **CM2-ONB6 Welcome gift for ad joiners** (idea 12) · L (plan; grants) · Depends: ONB3B. Goal: ad visitors get a cosmetic gift once. Accept:
    - (a) The server reads `player:GetJoinData().LaunchData`, accepts only the value the plan fixes (length-capped, parsed safely), and grants one cosmetic item (our own decor; no cash, no boost) once per player, idempotent, recorded in the profile.
    - (b) A short "welcome gift" notice through a string key; no gift for other launch data.
    - (c) The plan first checks whether the booked campaign carries launch data; if not, it stops there and the planner files the owner decision (what triggers the gift) in "Für den Owner am PC".
    - (d) Headless tests for parsing and the once guard; Studio with simulated launch data PASS.
- [ ] **CM2-STORM Snowstorm with double sale money** (owner addendum 3, DECISION_LOG "20 decorations and a hot chocolate vending machine"; aims at RC8, else first in RC9) · L (plan; money multiplier, weather effects) · Depends: ONB6 (pick order only). Goal: every 10 minutes a storm sweeps the village and tree sales pay double. Accept:
    - (a) `GameConfig.Storm` `IntervalSeconds` 600, `DurationSeconds` 75, `SaleMultiplier` 2, `WarningSeconds` 10 (PROVISIONAL); one shared module computes storm state from server time (start inclusive, end exclusive), used by server and client; nothing saved.
    - (b) The sale stores `stormMultiplier` on the order at the sale moment; cash and revenue get `salePrice × stormMultiplier` once; headless tests: schedule, a sale exactly at start (2x) and exactly at end (1x), a replayed request pays nothing more, the electric bonus and cocoa cups stay undoubled.
    - (c) Effects: denser snow (`Snow.client.lua`), fog and darker light (`LightingBlend`), wind sound on the existing volume; graphics quality 1–3 keeps a light version; HUD storm icon + countdown + "2x $" and a 10 s warning, string keys only.
    - (d) Studio: a storm starts on schedule for two clients at once, a sale during it shows double cash; full playtest PASS; phone `probe` 0 problems and frame time within the RC soak limits during a storm.
- [ ] **CM2-RC8 Release candidate before the ad** · S (Studio runs and docs only) · Depends: **CM2-SPAWNbF, CM2-SPAWNbT and CM2-SPAWNc (hard gate, all done 2026-12-01)**, CM2-ONB3 (done, Studio (d) PASS 2026-12-02), CM2-G18S and the Studio batch of the next run, then CM2-ONB3B, CM2-UIHALF, CM2-PLACEBAR, ONB6 and STORM as far as done by Thu 2026-12-03 (0f is done), and any fix task filed for them. Accept: as CM2-RC6 (standard checks, `runPlaytest {mode="full"}` and `{mode="soak"}` PASS, `art.luau verify` 0 pending 0 failed); `docs/RELEASE_CHECKLIST.md` B6b, the backlog header and "Für dich am PC" name the SHA and the owner step "publish from the one Studio place (fresh `rojo serve default.project.json`, then File → Publish to Roblox) before Fri 2026-12-04 21:00 CET"; PROGRESS lists which ONB tasks are in it. A FAIL keeps it open and the `planner` files a fix task before it. **Owner live checks after the RC8 publish (CM2-KID1, BLOCKED in Studio, still unverified):** RC8 also names them for the owner in RELEASE_CHECKLIST B6b, "Für dich am PC" and its PROGRESS entry: (1) "Being played by X – Join" teleports to that server (also from the "Join friend" pad, where a slow teleport must not claim an own lot; "server full" shows an error); (2) two real clients: player 1 Saves → Duo → code, player 2 "Join friend" → number pad → lands on player 1's lot; (3) an account without a save is playing after at most 2 taps. A FAIL gets a fix task. **In RC8 (planner/reviewer note 2026-12-02): CM2-BROWSE is done and in it** (customers browse 2-4 trees; Studio full run 85/85); PROGRESS lists it with the ONB tasks.
    - **Publish note (CM2-SAVESTAT, profile v2):** the RC8 publish must use "Restart servers for updates" (Creator Hub publish dialog); an old-build server rejects a v2 player profile as `ProfileCorrupt` (that player cannot open saves on it until the server restarts). RC8 names this in RELEASE_CHECKLIST B6b, "Für dich am PC" and its PROGRESS entry.
    - Also in the owner live checks (CM2-KID2, not verifiable in Studio): (4) with two real clients a teammate can use the lot computer; (5) a real join without a lot shows "Saves" on the rail.
- [ ] **CM2-PLACEICONS Illustrated placement-bar icons** (owner 2026-12-02, DECISION_LOG "HUD at half size"; `docs/UI_ICON_BRIEF.md` Batch 4) · M (plan; cut, upload, `UiAssets` entries and wiring, client and tooling only, as CM2-UIREF-ICONS2) · Depends: PC-25 (owner sheet), CM2-PLACEBAR. No RC8 blocker; ships in the first release candidate after it is done. Goal: the bar's buttons show illustrated icons. Accept:
    - (a) The 6 Batch 4 pieces of `assets/ui/raw/icon_sheet_4.png` are cut, cleaned, uploaded and recorded in `assets/ui/uploads.json` and `src/shared/UiAssets.lua` with provenance (ChatGPT image tool, date) as in batches 1-3.
    - (b) `StockingMode.client.lua`: Rotate `btn_rotate`, Row `btn_row`, Store (Return) `btn_return`, Place `btn_place`, GapDown `btn_gap_less`, GapUp `btn_gap_more`, Done `status_done` (batch 2), header icon the current species' `tree_*` art; `BreakAreaMode.lua` Rotate `btn_rotate`. A missing or unloaded image falls back to today's icon (a control is never blank); headless test with a fake asset table.
    - (c) Icons inside their buttons and the PLACEBAR (c) test still PASS; Studio desktop screenshot of the bar, H4b probe 0; `runPlaytest {mode="smoke"}` PASS.
- [ ] **CM2-ONB4 Next goal in the HUD and an early unlock** · L · Depends: RC8. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-ONB5 Return hooks** · M · Depends: ONB4. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-ONB7 Other players visible** · M · Depends: ONB5. Full entry: `docs/BACKLOG_LATER.md`.

**Launch item 0g: tree netting machine (owner 2026-11-30, DECISION_LOG "tree netting machine"; target before the 2nd Advent, 2026-12-06)**: order above; pick order NET1 → NET2 → NET3 → NET4 → RC9 right after CM2-RC8 (planner cut). Rules for all NET tasks: every sold tree is netted before loading; server authority over carry, netting and money; numbers from `GameConfig.Netting` (PROVISIONAL, DECISION_LOG); prompts ≤ 3 words with an icon or arrow (0f); player text through `Localization.lua` keys; the machine and its racks stand to the RIGHT of the receiving bays seen from the lot facing them (owner addendum 2) and keep the delivery lane, the bays and walkways clear at every lot level; Studio runs at once (core loop, saves, money); a core-loop change runs the full playtest; standard checks plus `lune run tools/check.luau` PASS.
- [ ] **CM2-NET1 Manual netting machine and the net-before-car flow** · L (plan; save schema 26, carry state, core loop; ONB3 took schema 25) · Depends: RC8 (0f and 0e first). Goal: a sold tree must go through the manual machine before it can be loaded. Accept:
    - (a) Orders carry `netStage`/`netMethod`; `CustomerOrderService.load` returns `NotNetted` for an un-netted order; schema 26 migrates open orders of older saves as netted (headless migration test with a schema-25 fixture).
    - (b) A manual machine (functional Part placeholder named for the CM2-NET2 art slot) stands right of the receiving bays per a new `Placement` entry; a MapLayout/keep-clear headless test proves it overlaps no bay, the delivery lane, the queue path or a walkway at every lot level from 0 to max.
    - (c) Carrying an un-netted order and holding "Net tree!" (`ManualPushSeconds` 2) nets it: the server checks carrier, reach and the machine lock (`MachineBusy` for a second tree, `OutOfReach` from afar); the carried tree turns into the netted look; the player loads it as today. Pickup trees show netted or un-netted.
    - (d) Reviews: `ReviewAllowanceSeconds` 15 subtracted from the pickup time of a netted order (floor 0), `expiresAt` extended by the same; headless tests: a fast netted load still gets 5 stars, no expiry caused by netting alone.
    - (e) Lot Worker: without a Netter it nets on its way to the car (existing saves keep auto-service); runner and `StudioTestService` load paths net first.
    - (f) A once-per-save hint (arrow over the machine plus "Net tree!") until the save's first netted order (save flag); ONB3's tutorial is not changed.
    - (g) Studio: full playtest PASS; manual flow sell → net → load PASS; `MachineBusy` and `NotNetted` seen; a rejoin with an open order keeps its net state.
    - (h) CM2-BROWSE (done 2026-12-02) keeps customers out of the placeholder `GameConfig.Customers.Npc.BrowseNettingZone` (lot frame minX 30, maxX 40, minZ 0, maxZ 10, inflated by `Clearance`; `NpcPath.browseKeepOut`): place the machine inside this box or move the box to the machine, and check it on mirrored plots (`NpcPath.toWorld`) and at every lot level; the browse keep-out test in `NpcPath_Test` must stay PASS.
- [ ] **CM2-NET2 Netting machine models** · MODEL · Depends: NET1 (art slots and placement). Goal: our own models after the owner's photo (no copy; provenance recorded). Accept: (a) manual machine: galvanized steel funnel on a four-leg stand with a net roll and push handle (quality tier set by the plan); (b) electric machine: housing around the funnel, motor box, conveyor rollers, status lamp and LEDs, power cable, clearly better looking than the manual one; an input rack and an output rack, each with 5 visible tree slots; (c) a generic net overlay that wraps any species and size (tree squeezed narrower plus net strands), used by pickup, carried and rack trees; (d) everything placed right of the receiving bays at every lot level, keep-clear test PASS (delivery lane, bays, walkways); `art.luau verify` 0 pending 0 failed; Studio look check desktop and phone; part counts within the plan's budget.
- [ ] **CM2-NET3 Netter employee** · L (plan; staff save role, atomic job claims) · Depends: NET1 (NET2 for the look). Goal: a hired Netter nets sold trees so the player does not have to. Accept: (a) new role `Netter` (hire $1,500 PROVISIONAL, counts toward the HQ employee capacity, energy as the Lot Worker, own beanie colour, a break-area seat); Employees tab card with icon and ≤ 3-word label; (b) job: claim the oldest un-netted order (atomic; a player then gets `AlreadyCarried`), carry it to the machine, net it, put it back on its pickup spot (manual) or into the input rack (electric, NET4); (c) the Lot Worker loads only netted orders while a Netter is hired; (d) headless tests for claim, release on despawn or tiredness, no double netting, save round-trip of the role; (e) Studio: hire, Netter nets, Lot Worker loads, review arrives PASS.
- [ ] **CM2-NET4 Electric netting machine at HQ 2** · L (plan; purchase debit, sale bonus, queue state) · Depends: NET2, NET3. Goal: an expensive upgrade that nets on its own and earns more per tree (owner addendum 1). Accept:
    - (a) Bought once at the lot computer when HQ level ≥ 2 for $10,000 (PROVISIONAL): one atomic server debit, idempotent on repeat requests (`AlreadyOwned`), `HqLevelTooLow` below HQ 2, save field round-trip; it then replaces the manual machine in the same spot right of the receiving bays (keep-clear test PASS at every lot level, racks included).
    - (b) "Drop tree" puts a carried un-netted order into the input rack (up to `InputCapacity` 5, `BucketFull` beyond); the machine nets one after another every `ElectricCycleSeconds` 5 into the output rack (`OutputCapacity` 5; it pauses while full); "Take tree" picks a netted tree up for the car; a rejoin resumes queued trees by server time.
    - (c) The tree is seen travelling through the machine (client animation of server state); lamp and motor run while working.
    - (d) Sale bonus: loading an electric-netted order credits `floor(salePrice × ElectricSaleBonus 0.25)` to cash and revenue once; headless tests: bonus on electric, none on manual, paid exactly once (a repeated load and a reload credit nothing), payback of about 200 sales at $200 noted in the test.
    - (e) Time in the input rack and machine is excluded from the review time (headless test); the Netter fills the input rack.
    - (f) Studio: buy, queue 5, watch the pass-through, take and load, bonus toast and cash PASS; prompts ≤ 3 words; phone `probe` 0 problems.
- [ ] **CM2-PEDS Passers-by** (owner addendum 3, DECISION_LOG "20 decorations and a hot chocolate vending machine") · M (plan; client-only ambient NPCs, no economy) · Depends: NET4 (pick order only). Goal: the village feels lively. Accept:
    - (a) Client-side walkers on fixed sidewalk and road-edge paths from `MapLayout`, `GameConfig.Passersby.MaxCount` 6 (3 at graphics quality 1–3), speed 6 (PROVISIONAL); no server NPCs, no remote, no economy effect.
    - (b) Headless test: every path stays off lots, the delivery lane, bays and the car road; walkers do not collide with players or cars.
    - (c) Studio: walkers seen along the road, never on a lot; full playtest PASS; phone frame time within the RC soak limits with a full lot and max customers.
- [ ] **CM2-RC9 Release with the netting machine** · S (Studio runs and docs only) · Depends: NET1, NET2 (NET3, NET4 if done by Sat 2026-12-05). Accept: as CM2-RC8 (standard checks, full and soak playtests PASS, `art.luau verify` 0 pending 0 failed); RELEASE_CHECKLIST B6b, the backlog header and "Für dich am PC" name the SHA and the owner step "publish from the one Studio place before Sun 2026-12-06"; PROGRESS lists which NET tasks are in it. NET1 never ships without NET2 (no placeholder machine live).

**Launch item 0h: 20 decorations and the hot chocolate machine**: order in 0h above; intro and full entries in `docs/BACKLOG_LATER.md` (CM2-SLIM run 13, 2026-12-02: they start after CM2-RC9).
- [ ] **CM2-DECO1 Cash decor shop and purchase** · L (plan; money, inventory, new remote action) · Depends: RC9. Goal: the 9 new decorations can be bought for cash and land in the decor crate. Accept:
- [ ] **CM2-DECO3 Place decor from the crate** · L · Depends: DECO1, NET1. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-DECO2a/2b/2c Models for the 9 new decorations** · MODEL · Depends: DECO3. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-COCOA1 Hot chocolate vending machine** · L (plan; money, customer simulation, save schema 28) · Depends: DECO3. Goal: a placeable machine that sells cocoa to customers and draws a few more of them. Accept:
- [ ] **CM2-DECO2d Hot chocolate vending machine model** · MODEL · Depends: COCOA1 (art slot). Accept: as DECO2a, plus a lit front panel and a visible cup spot where the customer stands.
- [ ] **CM2-DECO4a/4b Models for the 11 existing decorations** · MODEL · Depends: DECO3. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-RADIO1 HQ radio picks the music** · L · Depends: DECO4b (pick order). Full entry: `docs/BACKLOG_LATER.md`.
- [x] CM2-RADIO2 Radio and shelf model, done merged 2026-12-01, see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`

**Launch item 0i: HQ art upgrade** (owner 2026-12-01): HQART0–4 done; the common HQART rules and Accept: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`. Open: CM2-HQFX (stub below).
- [x] CM2-HQART0 Hero budget tier for the HQ models, done 2026-12-01, see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-HQART4 Mountain Chalet becomes a real cosy log cabin (HQ 4), done 2026-12-01 (`229b770`), see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-HQART3 Alpine Hut upgrade (HQ 3), done 2026-12-01 (`617a6bb`), see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-HQART2 Timber Pavilion upgrade (HQ 2), done 2026-12-01 (`ed826b0`), see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-HQART1 Sales Tent upgrade (HQ 1), done 2026-12-01 (`4c56e7c`), see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`
- [x] CM2-KAWN Fix `K.awning` stripe slope in the art kit, done 2026-12-01 (rot=(tilt,0,0); verified in Blender 5.2: front edge Z 2.38 < back edge Z 3.0; no model uses `K.awning`), see git history
- [ ] **CM2-HQFX Chimney smoke and warm interior light at the HQs** · M · Depends: RC9 (pick order). Full entry: `docs/BACKLOG_LATER.md`.

**Launch item 0d: vibe pass** (owner 2026-11-28 evening): done (VIBE1, VIBE2, VIBE2B–2D, VIBE3, VIBE3W, VIBE5, RAILSKIN, UISKIN, RC5FIX, HANG41, UIPOLISH, RC5, RC6; archive `docs/archive/BACKLOG_DONE_2026-11-29.md`), except:
- [ ] **CM2-VIBE4 Full UI redesign** (owner 2026-11-28, DECISION_LOG "full UI redesign in cream/beige" and "UI v2 from Figma, static skins uploaded") · plans `docs/archive/plans/CM2-VIBE4*.md` (archived by CM2-SLIM run 12) · *Status 2026-11-29: 4a–4g merged into `main` (branch `ui/vibe4` had 0 unmerged commits, deleted by CM2-CLEAN1) and live in RC7; open: the VIBE4b–g Studio steps (PROGRESS, known open checks) and the phone readings → 22a4 CM2-UIP, which ticks this line. Accept (a)–(f): archive "Archived by CM2-BLIDX".*

- [ ] **CM2-49T Record the owner's phone time for line 14** (Danach of PC-12; next run: right after the Studio batch) · S (docs only, no plan, no Studio run) · Depends: PC-12. Goal: the reviewer writes a PROGRESS.md entry "line 14 phone time (owner hand-test)" with the owner's time, device and remarks from the chat, and a status line under line 14. Accept: (a) the PC-16 pick is already in DECISION_LOG (2026-11-28); if the owner reports in chat that the game is published, the reviewer adds that date to that entry in the same commit; (b) time ≤ 3:00 → line 14 ticked and Gate A closed in the status header; time > 3:00 → line 14 stays open and the `planner` adds an M fix task right after line 14 (shorten the slowest step the owner names; delivery ETA and customer arrival values from `GameConfig` in the plan), placed at item 1 of the "1st Advent launch list", right after CM2-SUPP.
N6. **Launch order with art wiring.** After each launch-order task one art task whose Depends are met runs (MODEL rule 4); the "1st Advent launch list" above sets the Gate B order (done steps and the old chain: archive).
   - Gate C (after item 1; target start 2026-12-06): deferred launch items first (CM2-BLIDX and CM2-CHECK moved to 0e by the owner 2026-11-29): 21 **CM2-G18** (ticked by 21b **CM2-G18S**, pulled forward to item 1) → **CM2-44** (PC-20 during its run) → **CM2-ARTREF** (21a CM2-UISCAN and CM2-13D are done); then 26a **CM2-35a** (not before RC8 is published) → 26b **CM2-35b** → 26c **CM2-35c** → 27 **CM2-32/33** → 27a **CM2-G9c** → 27b **CM2-G9d** → 28 **CM2-45b** → 29 **CM2-28** → 30 **CM2-45c** → 31 **CM2-50**; then "After launch": 25a **CM2-SPLIT-a** → 25b → 25c → 22b **CM2-UI-TPL** (template repo only) → 32–37.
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
18a4. [ ] **CM2-SUPP Phone and locale readings of the CM2-SUPC batch** (planner 2026-11-27, Danach of PC-14; launch list item 1; next run: after CM2-49T, the playtester first asks for "PC-14 Telefon", in the same session also reads the phone steps of the "Studio-Test ausstehend" entries that name PC-14 (the reviewer removes each passed one), and ends with "PC-14 Desktop") · S (Studio readings and docs only; no code) · Depends: PC-14, 18a2, 18a3 (both done). Goal: close the readings CM2-SUPC and CM2-43 left open, on one build, at the PC-14 phone size and German locale. Every tap goes through the Studio-only client `StudioUiHook` `press` (CM2-UI1; no GUI clicks needed). Saves (create, play, delete in (c)) may go through the server `StudioTestHook` `saveAction` with the shape in `docs/TEST_PLAN.md` ("Hook `saveAction` argument shape", CM2-HOOKSA; the earlier BadArgument came from callers using another shape) or through the client `SaveAction` remote. Accept, each reading recorded with PASS/FAIL in PROGRESS.md:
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
21. [ ] **CM2-G18 Audio: HQ radio, music, effects, volume** (code done 2026-12-02, sounds pending owner pick + Studio; plan `docs/plans/CM2-G18.md`) · L (per-player volume is a new persisted profile field; `planner-high`) · Depends: CM2-40. Scope: effects and effects volume (music and its volume: CM2-MUSIC; the HQ radio: 0h CM2-RADIO1). Goal and Accept: plan `docs/plans/CM2-G18.md` (the old entry text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`).
    - Planner 2026-12-02: step 0 found only Notice; the effect IDs wait for the owner's pick (PC-24); the IDs and the Studio steps go to CM2-G18S, which ticks this line.
21a. [x] CM2-UISCAN Clear the 9 pre-existing `ui_scan` hits, done 2026-12-02 (plan `docs/plans/CM2-UISCAN.md`), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`
21b. [ ] **CM2-G18S Effect sound IDs from the owner's pick** (planner 2026-12-02, hasseln; next run: right after CM2-ONB3 (d), its Studio steps run in the Studio batch) · S (no plan; config, doc rows, one test table) · Depends: PC-24, CM2-G18 code (`main` 2a540a8). Steps: put the owner's IDs into `GameConfig.SoundEffects.SoundIds` (keys `Cash`, `Error`, plus `Notice = 17208361335` unless the owner rejects it); in `docs/AUDIO.md` add one row per key in the table format above it (title, creator, type, seconds, licence, verified) and change the "pending owner pick" heading and paragraph to the shipped state; in `tests/studio/Cases/GameConfig_Test.lua` (CM2-G18 block, `local approved`) list the same key → ID pairs and update the step-0 comment; the playtester verifies each ID in Studio Edit (GetProductInfo `AssetTypeId == 3`, PreloadAsync loads, 0.1–3 s) and then runs playtest steps 1-8 of `docs/plans/CM2-G18.md`. Accept: every shipped ID has a verified `docs/AUDIO.md` row; GameConfig test and check PASS; G18 Studio steps 1-8 PASS, recorded in PROGRESS; then tick CM2-G18 and remove its "Studio-Test ausstehend" entry.
22. [ ] **CM2-43 English-only strings and accessibility** · S · code, headless and desktop part done (be0adc9, 510a5c7); German locale and "+ N more" → 18a4 (h), which ticks this line. Full entry: archive.
   - Note (CM2-G14 review): bay labels (`BayFree`, `BayArriving`, `BayContents`) re-localize only on `AttributeChanged` while the server rewrites the English `Text` every 1 s, so a non-English client shows English on unchanged bays; fix before the language switch (re-localize on `Text` changes, or the server skips unchanged text).
22a. [ ] **CM2-UI Final UI redesign: own polished style** · M · split into 22a1–22a4 (planner 2026-11-27); ticked when all four pass (22a1, 22a2 done; open 22a3 through 22a3d, and 22a4). Full Accept (a)–(g), with the values of (b), (c), (e), (f) that 22a3d and 22a4 read: archive "Archived by CM2-BLIDX".
22a3. [ ] **CM2-UI3 Compact phone layouts** · M · part 1 done (plan `docs/plans/CM2-UI3.md`; (a), (c), (d)); (b) split into UI3D, UI3M (done) and UI3H; ticked when its phone readings pass (22a3d done 2026-12-02 by CM2-UIHALF: code done, phone readings queued for 22a4 CM2-UIP). Full entry: archive.
22a3d. [x] **CM2-UI3H Phone HUD at most 20 % of the screen** · M · merged into CM2-UIHALF 2026-12-02 (PC-15 resolved by the owner's half-size decision); ticked 2026-12-02 with CM2-UIHALF, no own run · Depends: CM2-UIHALF. Full entry: `docs/BACKLOG_LATER.md`.
22a4. [ ] **CM2-UIP Phone and tablet readings of CM2-UI** · S · Depends: PC-14, CM2-UIHALF (absorbed UI3H); also reads the UIHALF and PLACEBAR phone boxes. Full entry: `docs/BACKLOG_LATER.md`.
22b and 25a–25d, SLIM11 (after launch): full entries in `docs/BACKLOG_LATER.md`.
22b. [ ] **CM2-UI-TPL Swarve UI pack as an optional add-on in the template repo** · M · Depends: SPLIT-c. Full entry: `docs/BACKLOG_LATER.md`.
- 25a. [ ] **CM2-SPLIT-a Split Localization and WorldService** · M · Depends: CM2-50a. Full entry: archive.
- 25b. [ ] **CM2-SPLIT-b Split main.server, CustomerNpcService and StudioTestService** · M · Depends: CM2-SPLIT-a. Full entry: archive.
- 25c. [ ] **CM2-SPLIT-c Split CompanyStateService, BusinessState and their tests** · L (`planner-high`; save, money and inventory paths) · Depends: CM2-SPLIT-b. Full entry: archive.
- 25d. [ ] **CM2-SPLIT-d Split the other Luau files over 800 lines** · M · Depends: SPLIT-c. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-SLIM11 Protocol actions no code sends** · L · Depends: launch. Full entry: `docs/BACKLOG_LATER.md`.

**Gate C — by the 2nd Advent (2026-12-06)**: notes and full entries in `docs/BACKLOG_LATER.md` (CM2-SLIM run 13, 2026-12-02).
26a. [ ] **CM2-35a Lot appeal and server sales stats** · L · Depends: CM2-N2; RC8 published (dispatcher hold). Full entry: `docs/BACKLOG_LATER.md`.
26b. [ ] **CM2-35b Analytics tab** · M · Depends: 35a, LMTABS. Full entry: `docs/BACKLOG_LATER.md`.
26c. [ ] **CM2-35c Decor appeal, sightseers and tips** · L · Depends: 35a, 35b, DECO3. Full entry: `docs/BACKLOG_LATER.md`.
27. [ ] **CM2-32/33 Decor catalog, layout mode and stock zones** · L · Depends: CM2-35c. Full entry: `docs/BACKLOG_LATER.md`.
27a. [ ] **CM2-G9c Lot Manager at the HQ computer** · L · Depends: G9a, G9b. Full entry: `docs/BACKLOG_LATER.md`.
27b. [ ] **CM2-G9d HQ unlock content** · L + MODEL · Depends: G9a, G9b. Full entry: `docs/BACKLOG_LATER.md`.
28. [ ] **CM2-45b 2nd Advent event content** · M · Depends: CM2-45. Full entry: `docs/BACKLOG_LATER.md`.
29. [ ] **CM2-28 Balance pass and anti-exploit economy tests** · M · Depends: CM2-35a, CM2-35c. Full entry: `docs/BACKLOG_LATER.md`.
30. [ ] **CM2-45c 3rd and 4th Advent event content** · M · Depends: CM2-45b. For 2026-12-13 and 12-20 (content = a new `EventConfig.Events` entry each). Accept: as order 28 for each date.
31. [ ] **CM2-50 Final integration and regression** · S · Depends: everything done before. Accept: full Studio script PASS on the release commit, recorded in PROGRESS.md.

**MODEL tasks** (rules, done list, CM2-ARTREF, CM2-44, owner requests 2026-11-26 incl. CM2-13D): full text in `docs/BACKLOG_LATER.md`.
- [ ] **CM2-ARTREF Look check of the modelled art against the reference screenshots** · MODEL · Depends: PC-1. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-44 Art pass and removal of all Codex/CC0 models** · S · Depends: 12W, 13W, 14W. Full entry: `docs/BACKLOG_LATER.md`.

**After launch**, unapproved owner ideas and the **Version 2 update**: full text in `docs/BACKLOG_LATER.md`.
32. [ ] **CM2-R4 Strict Luau types for all of `src/shared`** · S · Depends: the Roblox definitions file in CI. Accept: `luau-lsp analyze` passes for all `src/shared` modules in CI.
33. [ ] **CM2-GAMEPAD Gamepad support** (PRODUCT_SPEC: after launch) · M.
34. [ ] **CM2-LANG In-game language switch (DE, ES, …)** · M.
35. [ ] **CM2-XSERVER Cross-server teammate matchmaking** · L.
36. [ ] **CM2-G17 Season pass** · S · Depends: owner OK (paid). Full entry: `docs/BACKLOG_LATER.md`.
37. [ ] **CM2-ROLLS Paid random rolls (version 2)** with disclosed odds and `PolicyService` restrictions · L · needs an owner decision at the time.
37a. [ ] **CM2-47D1 Confirm gamepass ownership before granting** (optional hardening, low priority; planner 2026-11-28) · L (purchases; `planner-high`) · Depends: CM2-50. Full entry: archive "Archived by CM2-BLIDX".
37b. [ ] **CM2-LOC13 Add the remaining Roblox auto-translation languages** · S · Depends: launch, B5.5. Full entry: `docs/BACKLOG_LATER.md`.
37c. [ ] **CM2-TRAFFIC Customer cars drive the village road; ambient traffic** · L · Depends: owner OK to schedule. Full entry: `docs/BACKLOG_LATER.md`.
37d. [ ] **CM2-NPCSNAP Customer snaps at the queue corner** · L · Depends: CM2-RC4. Full entry: `docs/BACKLOG_LATER.md`.
38. [ ] **CM2-V2-SPT Robux special trees orderable** · L · Depends: CM2-SUP, CM2-G9d. Full entry: archive "Archived by CM2-BLIDX".
39. [ ] **CM2-V2-PDC Premium decor works** · L + MODEL · Depends: CM2-32/33. Full entry: archive.
40. [ ] **CM2-V2-MOVE Move a display tree** · M · Depends: CM2-G14. Full entry: archive.
44. [ ] **CM2-V2-GIFT Gift button in the shop** · L (Robux, other player; the owner creates gift products) · Depends: CM2-46. Full entry: archive.
45. [ ] **CM2-V2-QSKIP Skip a quest for 5 Robux** · M (Robux) · Depends: CM2-G11. Full entry: archive.

### Owner inputs that unblock tasks
Open: PC-22, PC-24, PC-12, PC-25, PC-14, PC-1, PC-20, the Roblox group ID (line 18, optional), friends-test players (line 15), liked/disliked UI screenshots in `docs/art/ui-reference/` (22a, optional); the video/trailer idea waits for owner OK. Resolved PC entries: "Für den Owner am PC", `Erledigt`.

## Milestone gates
- P0: tools, unit tests, safe persistence and network foundation.
- P1: order -> delivery -> display -> NPC checkout -> rejoin playable in Studio.
- P2: realistic demand, customer behavior and staff automation.
- P3: upgrade/decor/quests/analytics implemented and persisted.
- P4: shared company, UI, input and localization verified.
- P5: original art polish, seasonal event, security and QA; no release without approval.
