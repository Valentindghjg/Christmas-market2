# Claude Code — development backlog
Updated: 2026-12-02 (planner, owner decision "one release before the ad": ad moved to Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET; one release CM2-RC10 (freeze Sun 12:00 CET, publish by 17:00 CET) replaces RC8 and RC9; PC-30 entfallen; new CM2-ONB6WIN first; NET1 and 35a hold lifted; Gate C back to 2026-12-06; before that the end-of-run refresh after hasseln). Earlier updates of this line: git history. Older done text: `docs/archive/BACKLOG_*.md`.
**hasseln picks from `docs/BACKLOG_INDEX.md`** and then reads only the chosen task's entry (`grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md`; a stub line here ending "Full entry: `docs/BACKLOG_LATER.md`" means the full entry is there). Index rule: "How to work".
Für dich am PC: **no PC entry blocks the first tasks of the next run (ONB6WIN, NET1). Resolve when you can, in this order: PC-24, PC-28 (wind loop, a chat answer "PC-28: Wind <id>"), PC-12, PC-14 (stay at the PC; set the phone only when the chat asks), PC-1 (Gate C); PC-20 comes up only in the CM2-44 run; PC-29 (25 decorations, answer only if you say no).** PC-30 (publish RC8) is gone: no RC8 release (owner 2026-12-02). The run order is "Next run" below. **Release plan (owner 2026-12-02, DECISION_LOG "one release before the ad"): your ad runs Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET. One release, CM2-RC10, goes live before it: code freeze Sun 2026-12-06 about 12:00 CET, then the Studio full and soak run; you publish from the one Studio place by about 17:00 CET with "Restart servers for updates" (RELEASE_CHECKLIST B6b; never while an agent has uncommitted code: `git status --short src tests assets/art default.project.json` must be empty); RC10 files your PC entry with the SHA and the live checks.** What is not done and green at the freeze ships after the ad; during the ad only hotfixes, no server restart without need. Last full test of `main`: `0d9c006` (2026-12-02, full 89/89, soak 8/8; never published). **Weekly limit until Sunday:** the 95 % cap does not end a run; when the limit is hit you trigger the weekly reset; if time is short, several code sessions may run in parallel (disjoint files and distinct save-schema numbers only, else one after another). Your Hub steps (`docs/RELEASE_CHECKLIST.md` B7): delete the API key "CM2 Place Publish"; archive the accidental private duplicate (universe 10779671861, optional); set devices (B5.5); under-16 access (1,000-Robux fee) is your decision. Releases after RC10: B6b, from the one Studio place; then CM2-LOC13.
Status: **launched, public (16+) since 2026-11-29**: live version 320 = RC7 `8033c74` (place 92354134900807, universe 10777859950; DECISION_LOG 2026-11-29 "Released"); the duplicate universe 10779671861 is private. Every task lands on `main` as an update the owner publishes per RELEASE_CHECKLIST B6b. Binding order = "Launch order"; pick order = the index.
- Open in Gate A: only line 14 (phone time: PC-12 → CM2-49T). Open PC entries: the section below, in its order. Done: PC-22, PC-27, PC-26, PC-25, PC-23 (2026-12-02); PC-21, PC-19, PC-18 (2026-12-01).
- Done except phone or locale readings (not ticked): 18a, 18a1, 19, 20, 22 (ticked by 18a4 CM2-SUPP, needs PC-14); 22a3 (code done 2026-12-02 by CM2-UIHALF, which absorbed 22a3d CM2-UI3H; phone readings queued for 22a4 CM2-UIP; PC-15 resolved 2026-12-02); 22a and CM2-VIBE4 (by 22a4 CM2-UIP).
- **Release process (owner 2026-11-29):** exactly one Studio experience (place 92354134900807); the owner publishes it after the B6b checks; no release files, no `release.project.json` publish, no worktrees. Test code from `default.project.json` is inert live (code reading, DECISION_LOG 2026-11-29). While the owner runs B6b, agents leave the working tree alone (no checkout, reset or stash).
- **Next run** (planner 2026-12-02, owner decision "one release before the ad"): hasseln step 1 checks the open PC entries, then picks from `docs/BACKLOG_INDEX.md`, ordered by impact on ad players: **CM2-ONB6WIN** (L, must be in RC10) -> **CM2-NET1** (no hold any more, straight to `main`; plan `docs/plans/CM2-NET1.md` + Amendment 1 wires the NET2 art) -> **CM2-ONB4** -> **CM2-ONB5** -> **CM2-ONB7** -> **CM2-DECO1** -> **CM2-DECO3** -> **CM2-NET3** -> **CM2-NET4** -> the rest in index order (STORMWIND with PC-28, G18S with PC-24, PEDS, the 0h models, COCOA1, RADIO1, LMTABS, HQFX, 49T, SUPP, UIP, Gate C through CM2-50 incl. 45c; rows `later` or `owner` are not part of it). **At the code freeze Sun 2026-12-06 about 12:00 CET hasseln stops picking and runs CM2-RC10**, whatever row is next; a task not done and green by then stays off `main` (`wip/<ID>` branch) and ships after the ad. The art lane runs beside the code lane (DECO2a-c and DECO4a/4b right after DECO3 lands; no Part placeholder goes live). Parallel code sessions: disjoint files and distinct schema numbers only (NET1 26, DECO3 27, COCOA1 28, next free 29). A task whose PC entry is still open is skipped that run.
- Owner decisions in force: reduced launch scope per Go/No-Go (2026-11-28); no Swarve pack in the game, it stays an optional template add-on 22b (2026-11-26); FPS measurements and captures gate no tick (2026-11-25).
- Hygiene: CM2-SLIM runs 13 and 15 (2026-12-02) moved the owner entries up to 2026-11-28/29 out of DECISION_LOG and the entries of tasks then planned after CM2-RC9 (incl. VIBE4, CM2-49, SUPP) to `docs/BACKLOG_LATER.md` (RC9 there now means CM2-RC10; the stub Depends here win). GitHub issues stay open until the owner closes them.

## Für den Owner am PC
Blockers only the owner can resolve (Studio, Rojo plugin, access, tools, decisions). The `planner` writes them during `hasseln` in the format of `.claude/skills/hasseln/SKILL.md`; the next run checks each `Prüfen` first, then starts its `Danach` task.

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
- Danach: CM2-G18S (nach CM2-STORMWIND; kommt in CM2-RC10, wenn bis zum Freeze So 2026-12-06 12:00 CET fertig; seine Studio-Schritte 1-8 laufen im Studio-Batch)
- WIP-Branch: none
- Seit: 2026-12-02, hasseln

### PC-28 Einen lizenzierten Wind-Loop für den Schneesturm auswählen (CM2-STORM)
- Status: offen
- Art: entscheidung
- Problem: Schritt 0 von `docs/plans/CM2-STORM.md` fand keinen lizenzierten Wind-Sound von 5-120 s Länge von einem erlaubten Ersteller (Regel in `docs/AUDIO.md`). Alle 6 Kandidaten waren zu lang (z. B. 97357579003831 mit 210 s, 1845180409 von APMOfficial mit 140 s). Der Sturm läuft deshalb ohne Wind (`GameConfig.Storm.WindSoundId` ist nil).
- Deine Schritte:
  1. In Roblox Studio Toolbox → Audio (oder im Creator Store) einen Wind- oder Schneesturm-Loop von 5-120 s von Roblox oder einem erlaubten Ersteller (`docs/AUDIO.md`) aussuchen.
  2. Die Asset-ID im Chat schreiben als „PC-28: Wind <id>“.
  3. Nichts kaufen.
- Prüfen: der Owner hat die ID im Chat geschrieben („PC-28: Wind <id>“), oder `docs/AUDIO.md` listet eine freigegebene Wind-ID.
- Blockiert: nur der Wind-Teil von CM2-STORM (der Rest ist fertig, `9ce4bd4`)
- Danach: CM2-STORMWIND (S, Reihenfolge: Index; kommt in CM2-RC10, wenn bis zum Freeze So 2026-12-06 12:00 CET fertig; seine Studio-Prüfung läuft im Studio-Batch)
- WIP-Branch: none
- Seit: 2026-12-02, hasseln

### PC-12 Tutorial auf dem Telefon selbst spielen und die Zeit stoppen (CM2-49, Zeile 14)
- Status: offen
- Art: studio
- Problem: Gate A hängt nur noch an der Spielerzeit von Zeile 14 („ein neuer Spielstand schafft das Tutorial auf dem Telefon-Simulator in unter 3 Minuten“), die nur ein Mensch messen kann (alle Funktionsschritte PASS). In der Go/No-Go-Zusammenfassung (CM2-50a) als „out“ geführt; die Zeit schließt Gate A nachträglich. Seit CM2-ONB3 (auf `main`) beginnt das Tutorial mit Starter-Bäumen; gemessen wird mit `main`.
- Deine Schritte:
  1. Roblox Studio mit dem Projekt-Place öffnen, genau ein Rojo verbinden (Port 34872; ein `rojo.exe`, `rojo serve default.project.json`), `main` aktuell.
  2. Test → Device: „iPhone 7“ (oder ein anderes Telefon) wählen, dann Play.
  3. Im Spielstand-Menü einen neuen Spielstand anlegen (Solo); in dem Moment eine Stoppuhr starten.
  4. Das Tutorial den Hinweisen nach spielen: einen Starter-Baum aus dem Abladeplatz tragen und aufstellen, den wartenden ersten Kunden an der Kasse bedienen, dann am Computer im Lot Manager Bäume bestellen. Stoppen, wenn der Hinweis verschwindet (Tutorial fertig).
  5. Im Chat schreiben: „PC-12: <Minuten:Sekunden>“ (z. B. „PC-12: 2:40“), dazu, falls etwas hakte, einen Satz. Den Test-Spielstand danach löschen.
  6. Play beenden und Test → Device wieder auf kein Gerät (Desktop) stellen.
- Prüfen: der Owner hat im Chat „PC-12: <Zeit>“ geschrieben, oder PROGRESS.md enthält die Owner-Zeit für Zeile 14.
- Blockiert: 14 CM2-49 (über CM2-49T)
- Danach: CM2-49T (docs only, braucht kein Studio; nach CM2-G18S)
- WIP-Branch: none
- Seit: 2026-11-26, hasseln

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
- Danach: 18a4 CM2-SUPP (nach CM2-49T, mit den Telefon-Schritten aus „Studio-Test ausstehend“); 22a4 CM2-UIP (Reihenfolge: Index) (22a3d CM2-UI3H ist in CM2-UIHALF aufgegangen)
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

### PC-29 20 oder 25 Dekorationen: Frost-Paket des 2. Advents bestätigen (CM2-45b)
- Status: offen
- Art: entscheidung
- Problem: Der Event-Shop des 2. Advents (6.-13.12.) verkauft das „Frost-Paket“ ($2.000, einmal pro Spielstand): 5 neue Frost-Dekos, je 3. Das hebt die Zahl der Dekorationen von 20 auf 25 (DECISION_LOG „2nd Advent event content“, R1). Dein „20 Dekorationen“ zählte die 5 Kerzenlicht-Items des 1. Advents als Event-Deko.
- Deine Schritte:
  1. Nichts tun, wenn 25 Dekorationen in Ordnung sind (Standard, geht in CM2-RC10 live).
  2. Sonst im Chat schreiben: „PC-29: nein“. Dann bekommt das Paket stattdessen 5 der 9 geplanten Deko-Shop-Items (`MarketGiftPile`, `MarketSnowyBench`, `MarketFirewoodStack`, `MarketSkateSign`, `MarketSantaMailbox`); geändert werden nur `EventConfig`, 5 Textschlüssel und die Test-Konstanten.
- Prüfen: der Owner hat „PC-29: nein“ geschrieben, oder CM2-RC10 ist veröffentlicht (dann gilt der Standard).
- Blockiert: nichts (CM2-RC10 wird nicht blockiert; ohne Antwort gilt der Standard)
- Danach: bei „nein“ ein S-Task für den Austausch der 5 Ids (vor dem RC10-Freeze, wenn möglich); sonst CM2-DECO4c (5 Frost-Modelle)
- WIP-Branch: none
- Seit: 2026-12-02, reviewer (CM2-45b)

#### Erledigt

- PC-30 (RC8 veröffentlichen) entfallen 2026-12-02: kein RC8-Release (Owner, DECISION_LOG "one release before the ad"); die Live-Checks (1)-(3), (6) gehen in den PC-Eintrag von CM2-RC10; Text: `docs/archive/BACKLOG_DONE_2026-12-02_RC10PLAN.md`.
- PC-22, PC-27, PC-26, PC-25, PC-15, PC-23 (2026-12-02) and PC-21, PC-18, PC-19 (2026-12-01), PC-2 to PC-11, PC-13, PC-16, PC-17 (to 2026-11-28) are resolved or obsolete; their text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM15.md` (section "Erledigt"), `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md` and older archives.

## Studio-Test ausstehend
Queue of tasks whose Studio playtest is deferred to the next batch run (skill `cm2-task`, step 3). The reviewer adds entries and removes each one after its batch steps pass. "(PC-22)" marks desktop readings (viewport 1564x730, runnable); phone steps need PC-14 (with CM2-SUPP); G18 steps follow CM2-G18S (PC-24). World screenshots stay BLOCKED (`screen_capture` renders the 3D world black); UI readings work. PASS evidence and the full intro: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`, `_SLIM14.md`, `_SLIM15.md` and PROGRESS.

**CM2-SKINRETRY** left the queue 2026-12-02 (end-of-run refresh): the RC8 release check on `0d9c006` logged "136 of 136 skin pieces failed after 3 attempts … retrying in the background", and after the full and soak runs the `skins` hook read total=136 complete=true ready=136 round=9, so steps 2-3 (background recovery) count as verified; the forced `skinsretry` reading is not repeated.

**Desktop batch 2026-12-02** (smoke 13/13 PASS): PASS entries lost their desktop part; CM2-UIFIX1 re-read the PCMENU, LMFIX and UICENTER FAILs (R3 remainder stays queued); BLOCKED entries keep their reasons. The batch left a test save "Toast Check" in the owner's Studio profile and the ONB6 guard set (owner may delete the save).

- **CM2-NET1** (plan `docs/plans/CM2-NET1.md`, ticked; code `3e43d2d`; full run 91/91 and steps 88-89 PASS 2026-12-02): open (look only, deferred): desktop 1564x730 screenshot of the manual machine (`Props/NettingMachineManual` art, `NetHint` arrow) and of a carried netted tree (`TreeNet` strands may read thin, NET2 deviation note); phone look with PC-14.
- **CM2-45b** (plan `docs/plans/CM2-45b.md`, ticked; code `0a5e4de`; steps 72 and 72b PASS 2026-12-02, smoke 15/15): open: one screenshot of the Frost Market panel (`eventNow` at 2026-12-06 12:00 UTC, Event rail button: title "Frost Market", countdown about "Ends in 6d 12h", one row "Frost Pack" $2,000) BLOCKED (`screen_capture` timed out); 72b part 2 already read the values, only the look is open.
- **CM2-PLACEICONS** (plan `docs/plans/CM2-PLACEICONS.md`, ticked; code `c3d44cb`; headless 1119/1119, status 126 ok): open (all Studio readings, deferred): desktop 1564x730 placement at a delivered bay: `StockingBar/Rotate|Row|Store|Done/Icon` show the art (ImageColor3 = `ArtTint`), `Place/Icon` = `art_btn_place`, Row on: `GapDown/GapUp` art with Text "", `Header` icon = species `art_tree_*`, button sizes unchanged, `KeyCap` clear of `Rotate/Icon`, `probe "StockingUI"` 0, screenshot; glyph/tinted fallback while skins time out; break-area `Rotate/Icon` = `art_btn_rotate`; phones 844x390 and 667x317 (PC-14); smoke with the batch.
- **CM2-ADVTILE** (plan `docs/plans/CM2-ADVTILE.md`, ticked; code `43737cf`; headless 1121/1121, status 135 ok): open (all Studio readings, deferred): the plan's Playtest steps 0-5 on desktop 1564x730 (tile art, `SnowArt` on every tile cap, menu `TileArt`, zoomed screenshots vs owner-feedback 03 and 04, `probe ""` 0) and on phones 844x390 and 667x317 (PC-14); smoke with the batch.
- **CM2-ADVART** (plan `docs/plans/CM2-ADVART.md`, ticked; code `246d783`; headless 1124/1124, status 136 ok): open (all Studio readings, deferred): the plan's Playtest steps 0-5 on desktop 1564x730 (`skins` 136/136, `Board` visible with the backdrop, `List` inside the cream panel, title icon `art_advent_wreath`, each `Door_N` `DoorArt.Image` = its state piece, no `Skin` child on the art doors, ready `Pulse.Scale` 1.08-1.12, `Door_6`/`Door_24` `SpecialBadge` >= 24 px, `Number` >= 16 px, open a ready door shows the `opened` art, `probe ""` 0, screenshot) and phones 844x390 and 667x317 (PC-14, list scrolls); smoke with the batch.
- **CM2-BREAKART** (plan `docs/plans/CM2-BREAKART.md`, ticked; model `0a9ef22`, wiring `4d801fb`; Studio step 45 `STAFF_BREAK` PASS 2026-12-02 incl. (b) checks and stool orientation): open: break-area screenshot (the 3D world renders black in the capture) and the phone look (PC-14).
- **CM2-NOLAYOUT** (plan `docs/plans/CM2-NOLAYOUT.md`, ticked; code `8956192`; steps 1-2 PASS 2026-12-02): plan steps 3-4 are manual or need a hook: (3) at the bay the Stock prompt opens `StockingUI` (MCP key input E unreliable; `StudioUiHook` `prompt` has no stock kind, so a hook kind or a manual press is needed) and the hint reads `Place the tree`; (4) key L away from the bay opens `StockingUI` on the lowest bay with trees (MCP keyboard BLOCKED; this also closes CM2-UIREF-HUD (3)); (5) phone 844x390 and 667x317 screenshots of the bay hint (PC-14). Steps 3-4 BLOCKED again in the 2026-12-02 desktop batch (no delivered bay hook; MCP keys). The desktop screenshot `CM2_PC22_bay_hint_3` showed the bay hint.
- **CM2-UIHALF** (plan `docs/plans/CM2-UIHALF.md`, ticked; desktop 1564x730 PASS 2026-12-02: Rail 146x224, tiles 64x72, Gamepass 134x52, `Hud` 160x153, tap areas = tiles, `probe ""` 0, ShopButtonTap opens `ShopPanel`): open: 1024x710 BLOCKED (viewport fixed, no size emulation); phones 844x390 and 667x317 (PC-14, UIP): column 92x122, `Hud` 128x95. Numbers: plan and archive SLIM14.
- **CM2-LMSTYLE-a** (plan `docs/plans/CM2-LMSTYLE-a.md`, ticked; code `ab90e30`; desktop readings PASS in the CM2-RC8 Studio run 2026-12-02, probe 0): open: phones 844x390 (column) and 667x317 (none): nothing clipped (PC-14).
- **CM2-LMSTYLE-c** (plan `docs/plans/CM2-LMSTYLE-c.md`, ticked; code `9bb8bd6`; desktop readings PASS in the CM2-RC8 Studio run 2026-12-02, probe 0): open: phones 844x390 and 667x317: nothing clipped, details stacked (PC-14).
- **CM2-LMSTYLE-b** (plan `docs/plans/CM2-LMSTYLE-b.md`, ticked; code `9c5ce71`; desktop readings PASS in the CM2-RC8 Studio run 2026-12-02, probe 0): open: phones 844x390 and 667x317: nothing clipped (PC-14).
- **CM2-LMSTYLE-0** (plan `docs/plans/CM2-LMSTYLE-0.md`, ticked; code `ad3ef11`; desktop readings PASS in the CM2-RC8 Studio run 2026-12-02, probe 0): open: phones 844x390 and 667x317 (PC-14, with CM2-SUPP).
- **CM2-UIFIX1** (plan `docs/plans/CM2-UIFIX1.md`, ticked; code `f51d42e`; R1, R2, R3 Lot Manager PASS 2026-12-02): open (R3 remainder, desktop 1564x730; the manager could not be closed via MCP or hook): with every window closed `Hud.AbsolutePosition.Y + 58` is 20 +-4 and `Rail` centre `Rail.Y + 58 + Rail.H/2` within 8 of 365; on-screen gaps of `QuestPanel` (expected 522,58,520,577, gaps 36/37) and `AdventPanel` (502,67,560,560, gaps 45/45), `probe ""` 0. Frames read while hidden matched. CM2-RC8 Studio run 2026-12-02: R3 values PASS again, read with the panels hidden (on-screen reading still open).
- **CM2-PCMENU** (plan `docs/plans/CM2-PCMENU.md`, ticked; code `4f8c6a5`): P1 desktop PASS 2026-12-02 (CM2-UIFIX1 R1: `ComputerTray` 568,216 428x262, `TitlePlaque` y 194 = tray y - 22, the intended straddle, gaps 194/194; rest of P1 PASS in the batch). Not read: tutorial arrow on the tile, screenshot vs `04_*`. P2 phone 844x390 and 667x317 (PC-14, with CM2-UIP): the same readings.
- **CM2-LMFIX** (plan `docs/plans/CM2-LMFIX.md`, ticked; code `f1fa3dc`): L1 desktop PASS 2026-12-02 (CM2-UIFIX1 R2: `ManagerCash` right 1510 = close 1516 - 6, no overlap, first card 120 px below the list top as designed: ClipInset 8 + band 112, `CanvasPosition.Y` 0). L2 phone 844x390 and 667x317 (PC-14, with CM2-UIP): the same readings.
- **CM2-UICENTER** (plan `docs/plans/CM2-UICENTER.md`, ticked; code `c070780`): U1 desktop: `LotManager` 12,12 1540x648 PASS (gaps 12/12, CM2-UIFIX1 R3); see the CM2-UIFIX1 entry for the rest. U2 phone 844x390 and 667x317 (PC-14, with CM2-UIP): the same readings.
- **CM2-STORM** (plan `docs/plans/CM2-STORM.md`, ticked; code `9ce4bd4`): steps 3-5 and runner step 86 PASS 2026-12-02 (Studio Edit mode, `runPlaytest full` 88/88). Open: step 6 visual readings, desktop 1565x730 and 1024x710 and two clients (PC-22), phones (PC-14). Wind: PC-28, then CM2-STORMWIND. Values: archive SLIM14.
- **CM2-ONB6** (plan `docs/plans/CM2-ONB6.md`, ticked; code `73daba2`; Studio step 87 PASS; desktop toast text PASS 2026-12-02: text fits 279x15 in the 460x44 toast; the capture is BLOCKED because the toast hides): open: plan Playtest step 3 on a phone (PC-14); trigger `welcomeGiftFirstJoin {at=1796587200}`, `welcomeGiftClear`, rejoin.
- **CM2-PLACEBAR** (plan `docs/plans/CM2-PLACEBAR.md`, ticked; code `02546e0`): plan steps 1-4: desktop 1568x730 and 1024x710 (PC-22) plaque/garland/KeyCap fit, `probe "StockingUI"` 0; phones 844x390 and 667x317 (PC-14); step 4 smoke PASS in the batch.
- **CM2-DECO2a** (plan `docs/plans/CM2-DECO2a.md`; models done 2026-12-02; Studio not run): look check of `Decor/MarketGiftPile`, `MarketSnowyBench`, `MarketFirewoodStack` placed on a lot, in DECO3's Studio playtest (no placement before it).
- **CM2-DECO2b** (plan `docs/plans/CM2-DECO2b.md`; models done 2026-12-03; Studio not run): look check of `Decor/MarketSkateSign`, `MarketSantaMailbox`, `MarketLanternRow` placed on a lot, in DECO3's Studio playtest (no placement before it).
- **CM2-DECO2c** (plan `docs/plans/CM2-DECO2c.md`; models done 2026-12-03; Studio not run): look check of `Decor/MarketLightArch`, `MarketCarouselHorse`, `MarketChristmasPyramid` placed on a lot, in DECO3's Studio playtest (no placement before it). The arch's `Collider_Body` is one solid box; DECO3 or a later task splits it so players can walk through.
- **CM2-ONB3B** (plan, ticked): Stock trail on the arriving bay (needs a hook that keeps an order in transit), `SoundService.Effects.Cash` and first-sale sound (after CM2-G18S), desktop screenshots (PC-22), phone readings (PC-14).
- **CM2-G18** (plan `docs/plans/CM2-G18.md`, code committed, NOT ticked; `SoundIds = {}` until CM2-G18S): plan playtest steps 1-8 after CM2-G18S, source check first.
- **CM2-SPAWNb** (plan with A1, A2, ticked): J7 on phone 666x374 (PC-14); BLOCKED by the plan -> JoinFlow_Test + CM2-RC8: `JoinSaveId`, `PlotPickSaveId`, teleport, two clients, "server full".
- **CM2-KID3** (plan, ticked): T4 phone 666x374 (PC-14). BLOCKED (no hook reaches the state): quest panel, event shop and shop error lines, stocking reason line with `ErrorBadge`, T2 no-trees half; needs a studio-only hook (e.g. `ui.forceStatus`, `stocking.forceReason`).
- **CM2-KID3b** (ticked): "Claim day N" not reached; phone 666x374 (PC-14). **CM2-KID3c** (ticked): team rows with a co-op save, `saveError*` lines (no hook); phone 666x374 (PC-14).
- **CM2-PLAQUE** (ticked): `probe` with the plaque on finder, Music, Team, save picker, friend code pad, Stocking bar header, Break area header; 1920x1080, 1024x710 and phone 666x374.
- **CM2-UIREF-LM, LMb, LMc** (ticked): phone 844x390 and 667x317 readings (`probe` 0, InfoText and bottom bar fit; PC-14); desktop `RecentOrder1` layout and states `noFreeBay`, `notEnoughBays`, `supplierOutOfStock`, `recommendNothing`, `recentOrderPreparing` not reached (PC-22).
- **CM2-UIREF-HUD** (plan, ticked): (1) desktop geometry (PC-22); (2) phone 844x390 and 667x317 (PC-14). (3) the L key moved to the CM2-NOLAYOUT entry, (4) is obsolete. Superseded in part by CM2-UIHALF.
- **CM2-SAVESTAT** (ticked): desktop and phone 844x390 screenshots of the save panel, `probe ""` 0 (long day/cash, German text; PC-22); profile v2 read from the DataStore. **CM2-PRICEFIT** (ticked): desktop PASS 2026-12-02 (`AutoPricing` 324x44, `probe ""` 0); nothing open.
- **CM2-UIREF-ICONS, ICONSb, ICONS2, ICONS3** (plans, ticked; desktop 2026-12-02 partly PASS: `skins` 120/120 ready, HUD icons visible; the per-plan art list was not run and stays open): the art readings of each plan (tile, tab, save card, plot picker, skin and plaque images, staff and mood icons, door corner art), screenshots, `probe ""` 0. Per-plan lists: archive SLIM14 and the plans.
- **CM2-HQART1..4** (plans `docs/plans/CM2-HQART<n>.md`, ticked; Studio not run): per tier a road screenshot; TEST_PLAN steps 21, 58, 59, 66; computer prompt reachable. **CM2-13D** (ticked): `Computer` attachment <= 1.5 studs above the desk (BLOCKED: no desk-top part name); tier footprints.
- **CM2-OFFERPOP** (plan, ticked): O6 phone 666x374 (popup, `probe "OfferUI"` 0, Close 44x44; PC-14, UIP); O5 purchase dialog not seen.
- **CM2-VIBE1** (ticked): in a place built with `rojo build` (serve did not apply the Lighting children): client Lighting at ClockTime 14 and 22, `NightLight`, snow rate 60, step 61, `Technology` Future; quality 1-3 BLOCKED. **CM2-RC4 residual**: snow quality 1-3, ORD save switch, phone looks -> UIP. **CM2-UICLIP** (ticked): desktop `probe` 0 on PlotPicker (no hook route).
- **CM2-SUP** (plan; 18a): phone 666x374 readings → SUPP (b).
- **CM2-TUTHOOK** (18a2, ticked): tutorial target moves `AddRecommended` → `OrderTrees` after `resetTutorial`, on a fresh save → SUPP (c).
- **CM2-A1** (plan; 19): phone readings → SUPP (d).
- **CM2-45** (plan; 20): phone readings → SUPP (e).
- **CM2-GATEW** (plan `docs/archive/plans/CM2-GATEW.md`, ticked): name board readable from the road at phone size → SUPP (f).
- **CM2-14W** (plan `docs/archive/plans/CM2-14W.md`, ticked): 6-plot facing and the `#n` label at phone size → SUPP (f).
- **CM2-VIBE5 B1, B2, B3** (ticked; steps 21, 56, 64 PASS): road screenshot of green firs (BLOCKED).
- **CM2-43** (no plan; 22): German Roblox locale reads English, the "+ N more" cart line → SUPP (h).
- **CM2-UI1** (plan `docs/archive/plans/CM2-UI1.md`; 22a1, ticked): phone and tablet → UIP.
- **CM2-UI3M** (plan; 22a3c, ticked): phone readings of the Lot Manager → UIP.
- **CM2-UI3D** (plan `docs/archive/plans/CM2-UI3D.md`; 22a3b, ticked): phone readings and the overlap rule (no H4b probe in the runner) → UIP.
- **CM2-RAILSKIN** (ticked): label fit of the Advent and Event rail buttons (hidden so far); 1024x710 and phone 667x317 `probe "HudRailUI"` 0 -> UIP.
- **CM2-UIPOLISH** (ticked): with `DailyClaimable` or advent card due, open and close a window: `MiniDaily`/`MiniAdvent` stay, no nil-call; Closed/Paused pill; 1024x710 and phone 667x317 `probe ""` 0 -> UIP. "MemoryStoreService InternalError ... _Studio" is noise.

## How to work
- Pick the next task from `docs/BACKLOG_INDEX.md` (column `#` = pick order) and read only its entry here (grep by ID). Work in dependency order ("Rules for the order"); a task ends with implementation, tests, a PROGRESS entry, the commit SHA and reviewer evidence, never on code generation alone.
- **Index rule (CM2-BLIDX):** every agent that ticks a task, files one, or changes its status, depends or PC entry updates the task's row in `docs/BACKLOG_INDEX.md` in the same commit (a ticked task's row is removed, the rows after it are renumbered); a change to "Studio-Test ausstehend" also updates the index queue line. The reviewer checks it before committing. Each open task has exactly one open-checkbox entry here and one index row.
- CM2-01..CM2-50 are **planning IDs**; `(#n)` is the GitHub issue `https://github.com/Valentindghjg/Christmas-market2/issues/n` (CM2-01..19 → #1–#19, CM2-20..50 → #21–#51; the P0–P5 mapping: `docs/archive/BACKLOG_DONE_2026-11-29.md`). The owner closes an issue when the line that covers it is done. Publication and paid actions require explicit owner approval.
- Old follow-up IDs (2026-11-21 review) and the lines that cover them: CM2-R2 → closes with CM2-44; R4 → 32; G8 → 26; G9 → 27a, 27b; G13 → 27; G17 → 36; G18 → 21.
- **Repo hygiene:** `.claude/settings.local.json` exists, is not git-ignored and must never be committed; stage files by name, never `git add -A` or `git add .`.

## Recurring task: CM2-SLIM repo hygiene (owner decision 2026-11-24)
One `cm2-task` per run, ID `CM2-SLIM` plus its date. **Tier S**: no planner; `implementer` (Sonnet medium) works from the plan below; `reviewer` puts `(CM2-SLIM)` in every commit subject (the due check finds the last run by it). Old wording of this section: archive (CM2-SLIM4).

**Due** (hasseln step 2 checks it before picking a task; by hand: `cm2-task CM2-SLIM`) when any holds: no commit subject has `CM2-SLIM` yet; 8 or more `feat`/`fix` commits since the last one (`git log --oneline <last SLIM sha>..HEAD | grep -cE "^[0-9a-f]+ (feat|fix)"`); `docs/CLAUDE_BACKLOG.md` or `docs/DECISION_LOG.md` over 80 KB, or `CLAUDE.md` over 16 KB; the next task is CM2-47 (QA) or CM2-48 (release candidate); or the open tasks and the index rows differ in number (`grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md` vs `grep -cE '^\| [0-9]+ \|' docs/BACKLOG_INDEX.md`; that run rebuilds the index rows from the backlog entries).

**Plan:** Goal, Method, Find, Fix, File-do-not-fix and Accept stand unchanged in the standing plan `docs/plans/CM2-SLIM.md` (tier S; moved by CM2-SLIM4b); each run passes that path to `implementer`. Open entries of tasks filed to start after CM2-RC9 (now CM2-RC10) live in `docs/BACKLOG_LATER.md` (run 13; stubs stay here); the method for it: the plan's Amendment 1.

Runs: 2026-11-25 (first run); 2026-11-26 (run 2, 5c3a7ef, 8c08663); 2026-11-27 (run 3, a3c0ba5, 919bb1e); 2026-11-28 (run 4, 88c5151, 701cc4c); 2026-11-28 (run 5, be07834, 9e6686e, e219f3e); 2026-11-28 (run 6, f6e2bfc, dff3698, 96b831d); 2026-11-29 (run 7, inside CM2-CLEAN1); 2026-11-30 (run 8, 3d787d2 and the commit adding this line); 2026-12-01 (run 9, commits tagged CM2-SLIM); 2026-12-01 (run 10, commits tagged CM2-SLIM); 2026-12-01 (run 11, commits tagged CM2-SLIM); 2026-12-02 (run 12, commits tagged CM2-SLIM); 2026-12-02 (run 13, commits tagged CM2-SLIM; planner Amendment 1); 2026-12-02 (run 14, commits tagged CM2-SLIM); 2026-12-02 (run 15, commits tagged CM2-SLIM). Follow-ups CM2-SLIM1..10 and SLIM4b are done (archives); the splits 25a–25c come after launch.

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
| **C — December scope** | 2026-12-06, code freeze about 12:00 CET, release CM2-RC10 (owner 2026-12-02, DECISION_LOG "one release before the ad"; 12-13 earlier the same day) | Deferred launch items 21 CM2-G18, CM2-13D, CM2-44, CM2-ARTREF; then order 26–31; plus any launch-list item cut on 2026-11-28. What misses the freeze ships after the ad (from Thu 2026-12-10 09:00 CET). |
| **After launch** | — | 25a–25c CM2-SPLIT-a/b/c, 22b CM2-UI-TPL, order 32–37d, then Version 2. |

### 1st Advent launch list (owner 2026-11-27)
Binding (a PC entry's "Danach" pointing here means this list). hasseln step 1 checks each PC `Prüfen` field; a task whose PC entry is open is skipped for that run. If Rojo drops again, the planner reopens PC-11 and Studio criteria go to "Studio-Test ausstehend" (code work goes on). Done: 0 (Go/No-Go, released 2026-11-29), 0a–0c (RCs `ce265b6`, `f181bb9`, `a8c8ef3`), 0d (vibe pass through RC5, RC6, RC7), 23–25, CM2-CLEAN1, CLEAN2, BLIDX (text: `docs/archive/BACKLOG_DONE_2026-11-28.md`, `docs/archive/BACKLOG_DONE_2026-11-29.md`).
0f. **Kid-simple UI** (owner 2026-11-30, highest priority): **done 2026-12-02** (ONB1, KID1–KID3c, SPAWNa–SPAWNc, PLAQUE, UIREF-LM, LMb, HUD, SAVESTAT, UIREF-ICONS, BROWSE; the full order text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`); all of it is on `main` and ships in CM2-RC10. Its Studio leftovers wait in "Studio-Test ausstehend"; left beside it: CM2-LMTABS (index order) and CM2-KID2b (not in the order).
0e. **Cleanup, then first-session onboarding** (owner 2026-11-29; after 0f, ahead of every other open item below): CLEAN1 (done) → CLEAN2 (done) → **CM2-BLIDX** (done) and **CM2-CHECK** (both pulled forward by the owner 2026-11-29, ahead of the ONB1 commit) → **CM2-ONB1** → ONB2 (merged into CM2-SPAWN, 0f) → ONB3 → ONB3B → CM2-UIHALF (done 2026-12-02, `bf662c8`) → CM2-PLACEBAR (done, `02546e0`) → CM2-STORM (done, `9ce4bd4`; Studio steps queued, wind: PC-28) → **CM2-UICENTER** → **CM2-LMFIX** → **CM2-PCMENU** (owner 2026-12-02; visible UI fixes first, base chat 2026-12-02; aim at RC8) → **CM2-ONB6** → CM2-NOLAYOUT → **CM2-UIFIX1** → CM2-LMSTYLE-0/a/b/c (done) → CM2-RC8FIX1 (done) → CM2-RC8 (done as the tested cut `0d9c006`, never published: RC8 dropped 2026-12-02) → CM2-SKINRETRY (done) → **CM2-ONB6WIN** (owner 2026-12-02, first pick) → after CM2-NET1: **ONB4** → **ONB5** → **ONB7** (owner order by impact on ad players) → CM2-STORMWIND (PC-28, with the rest). What misses the CM2-RC10 freeze ships after the ad.
0g. **Tree netting machine** (owner 2026-11-30, DECISION_LOG "tree netting machine"; order owner 2026-12-02): **CM2-NET1** (second pick, after ONB6WIN) → **CM2-NET2** (models done, ticked through NET1 and NET4) → after ONB4/5/7 and DECO1/DECO3: **CM2-NET3** → **CM2-NET4** → **CM2-PEDS** (owner addendum 3, with the rest). Each ships in CM2-RC10 if done and green at the freeze; NET1 never ships without the NET2 art.
0h. **20 decorations and the hot chocolate machine** (owner 2026-11-30, DECISION_LOG "20 decorations and a hot chocolate vending machine"; owner order 2026-12-02: DECO1 and DECO3 right after ONB7, the rest with "the rest"; in CM2-RC10 if done by the freeze; no decoration is sold or placeable live without its landed model, planner 2026-12-02): **CM2-DECO1** → **CM2-DECO3** → **CM2-DECO2a** → **DECO2b** → **DECO2c** → **CM2-COCOA1** → **CM2-DECO2d** → **CM2-DECO4a** → **DECO4b** → **CM2-DECO4c** → **CM2-RADIO1** (owner 2026-11-30, HQ radio; CM2-RADIO2 merged into 0i, planner 2026-12-01).
0i. **HQ art upgrade** (owner 2026-12-01, DECISION_LOG "HQ art upgrade, modeler on high effort"; runs in the parallel art lane beside the code lane and never blocks CM2-RC10): code lane **CM2-HQART0** (tiny, tools only, picked right after CM2-SPAWNc) unblocks the art lane: **CM2-HQART4** → **CM2-HQART3** → **CM2-HQART2** → **CM2-HQART1**; code lane **CM2-HQFX** (chimney smoke, warm light) with the rest (index order). Ships in the first release candidate after each task is done.
1. **Pick order to the freeze** (owner 2026-12-02, DECISION_LOG "one release before the ad"; order: the header "Next run"): CM2-ONB6WIN → CM2-NET1 → ONB4 → ONB5 → ONB7 → DECO1 → DECO3 → NET3 → NET4 → the rest: CM2-STORMWIND (PC-28), 21b CM2-G18S (PC-24), PEDS, the 0h models, COCOA1, RADIO1, LMTABS, HQFX, CM2-49T (PC-12), 18a4 CM2-SUPP (PC-14; ticks 18a, 18a1, 19, 20, 22), 22a4 CM2-UIP (PC-14; ticks 22a3, 22a and CM2-VIBE4), Gate C → **CM2-RC10** at the freeze (Sun 2026-12-06 about 12:00 CET). Any M fix task filed for a FAIL goes right after the failing line. Done earlier: CM2-SLIM, ONB3 (d), the desktop Studio batch, UIFIX1, 0e through RC8FIX1 and the RC8 cut, SKINRETRY, 45b, PLACEICONS, ADVTILE, ADVART, NET2 models. The friends test (line 15) stays optional.
2. Then **Gate C** (N6), from 21 CM2-G18 (ticked by 21b CM2-G18S under item 1); the RC8 hold on CM2-35a is lifted (2026-12-02). Owner 2026-12-02: the whole December scope (Gate C through CM2-50; rows `later` and `owner` excluded) is the target for CM2-RC10 on Sun 2026-12-06; what misses the freeze ships after the ad. CM2-45c (3rd Advent, live from 2026-12-13 00:00 UTC): in RC10 if done, else in the first update after the ad (from Thu 2026-12-10 09:00 CET).
- **Cut line (applied):** CM2-50a listed CM2-49T, CM2-SUPP, CM2-UI3H and CM2-UIP as "out of 1st Advent launch"; they come as post-launch updates. RC8 (tested cut `0d9c006`) and RC9 are dropped (owner 2026-12-02). **RC10 cut:** code freeze Sun 2026-12-06 about 12:00 CET; ONB6WIN must be in it; everything else done and green by then goes in, the rest ships after the ad (from Thu 2026-12-10 09:00 CET); no Part placeholder live (NET1 only with the NET2 art, a decoration only with its model).

**Launch item 0f: kid-simple UI (owner 2026-11-30, PRODUCT_SPEC top bullet "Kid-simple UI", DECISION_LOG "kid-simple UI")**: order above. Rules 1–7 (pictures before words; label ≤ 3 words, hint ≤ 6, error ≤ 8; one thing at a time; start in ≤ 2 taps; HUD cash + day/time + one goal, rail Shop/Quests/events, Lot Manager and settings at the HQ computer (owner 2026-11-30); tree rows picture + price + −/+; toasts ≤ 5 words; en + de keys with a text-length check) are in the PRODUCT_SPEC bullet. Rules for all KID tasks: server authority unchanged; player text only through `Localization.lua` keys, shortened in place; UI through `UiTheme`/`UiKit` in the VIBE4 style with our own code-drawn icons; no feature removed, only moved behind a tap (owner exception: Hide HUD removed 2026-11-30); Studio at once (KID1 touches saves and world wiring; KID2 and KID3 are the visible launch change); every Accept includes Studio screenshots or UI readings at desktop and phone size, the UI probe (`probe`/ui_scan) 0 and `lune run tools/check.luau` PASS. The planner may raise a tier or split a task.
- [x] Item 0f done, one line each in `docs/archive/BACKLOG_DONE_2026-12-02_SLIM14.md`: CM2-KID1, CM2-KID2, CM2-KID3, CM2-KID3b, CM2-KID3c, CM2-OFFERPOP (2026-11-30 to 2026-12-01).
- [ ] **CM2-KID2b Server gate: supplier actions only at the lot computer** · L · Depends: KID2. Full entry: `docs/BACKLOG_LATER.md`.
- [x] Item 0f done, one line each in the archive SLIM14: CM2-SPAWNa, CM2-SPAWNb, CM2-SPAWNbF, CM2-SPAWNbT, CM2-SPAWNc, CM2-PLAQUE, CM2-UIREF-LM, CM2-UIREF-LMb, CM2-UIOPEN, CM2-UIREF-LMc (2026-12-01).
- [ ] **CM2-LMTABS Catalog and Analytics tiles in the Lot Manager** · M · Depends: UIREF-LMb. Full entry: `docs/BACKLOG_LATER.md`.
- [x] Item 0f done, one line each in the archive SLIM14: CM2-UIREF-HUD, CM2-SAVESTAT, CM2-UIREF-ICONS, ICONSb, ICONS2, ICONS3, CM2-PRICEFIT, CM2-KID2a, CM2-BROWSE (2026-12-02).

**Launch item 0e: cleanup, then first-session onboarding (owner 2026-11-29, DECISION_LOG "repo cleanup first, then first-session onboarding overhaul")**: order above. Ad campaign (owner, moved 2026-12-02): Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET; ONB1, ONB3, ONB3B, ONB6 with ONB6WIN (ONB2 merged into CM2-SPAWN), ONB4, ONB5 and ONB7 aim to be in CM2-RC10 before it. Rules for all ONB tasks: server authority; rewards and grants idempotent and once per save or player; player text only through `Localization.lua` keys; UI through `UiTheme`/`UiKit` in the VIBE4 style; Studio per `cm2-task` (every ONB task touches saves, money, rewards or world wiring, so Studio runs at once); standard checks. The planner may raise a tier.
- [x] Item 0e done, one line each in the archive SLIM14: CM2-CLEAN1, CM2-CLEAN2, CM2-BLIDX, CM2-CHECK, CM2-ONB1, CM2-ONB2 (2026-11-29 to 2026-11-30).
- [x] Item 0e done, one line each in `docs/archive/BACKLOG_DONE_2026-12-02_PLAN15.md` (with the LMSTYLE rules): CM2-ONB3, ONB3B, UIHALF, PLACEBAR, ONB6, STORM, UICENTER, UIFIX1, LMFIX, NOLAYOUT, PCMENU, LMSTYLE-0, -a, -b, -c (2026-12-02; LMSTYLE-c `9bb8bd6`, ticked by the planner 2026-12-02 from the reviewer's record).
- [x] CM2-RC8FIX1 done 2026-12-02 (code `55e2dab`), text in `docs/archive/BACKLOG_DONE_2026-12-02_RC8FIX1-SKINRETRY.md`.
- [x] **CM2-RC8 Release candidate before the ad** · S · done 2026-12-02 (first cut `55e2dab`: full 88/88, soak 8/8, checks 1108/1108; release check repeated on `main` `0d9c006`: full 89/89, soak 8/8, checks 1124/1124, art 72/0/0, so `0d9c006` is the tested RC8 code SHA; never published: RC8 dropped 2026-12-02, PC-30 entfallen, its content ships in CM2-RC10); full entry: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM15.md`.
- [x] CM2-SKINRETRY done 2026-12-02 (code `8de4f4a`; background retry verified in the RC8 release check: 136/136 ready, round 9), text in `docs/archive/BACKLOG_DONE_2026-12-02_RC8FIX1-SKINRETRY.md`.
- [x] **CM2-ONB6WIN Welcome-gift window follows the moved ad** · L · done 2026-12-02 (code `a7360d3`, plan `docs/plans/CM2-ONB6WIN.md`, checks 1147/1147, Studio smoke 14/14 and step 87 PASS). Full entry: `docs/archive/BACKLOG_DONE_2026-12-02_ONB6WIN.md`.
- [ ] **CM2-STORMWIND Wind loop for the snowstorm** (planner 2026-12-02, hasseln; Danach of PC-28; in "the rest" of the pick order; in CM2-RC10 if done by the freeze) · S (no plan; one config value, one doc row, one test table) · Depends: PC-28, CM2-STORM (done, `9ce4bd4`). Goal: the snowstorm plays the owner-picked wind loop. Steps: set `GameConfig.Storm.WindSoundId` (`src/shared/GameConfig.lua`) to the owner's ID; in `docs/AUDIO.md` add the wind row in the table format (title, creator, type, seconds, licence, verified) and replace the "WindSoundId is nil" paragraph with the shipped state; if `tests/studio/Cases/GameConfig_Test.lua` or `Storm_Test` checks `WindSoundId`, list the same ID there. The playtester verifies the ID in Studio Edit (GetProductInfo `AssetTypeId == 3`, PreloadAsync loads, 5-120 s, allowed creator per `docs/AUDIO.md`); the Play check rides in the Studio batch. Accept:
    - (a) `WindSoundId` is the owner's ID; `docs/AUDIO.md` has a verified row for it; `lune run tools/check.luau` and the headless tests PASS.
    - (b) Studio Edit: the ID check above PASS, recorded in PROGRESS.
    - (c) Studio batch (queued in "Studio-Test ausstehend"): `stormNow {mode="warning"}`, 6 s into the storm `SoundService.Effects.StormWind.IsPlaying` true and `Looped` true (CM2-STORM plan step 4); `stormNow {mode="end"}` → within 6 s `IsPlaying` false; then `{mode="auto"}`.
- [x] CM2-BREAKART done 2026-12-02, line in `docs/archive/BACKLOG_DONE_2026-12-02_PLAN15.md`.
- [x] **CM2-PLACEICONS Illustrated placement-bar icons** · M · done 2026-12-02 (code `c3d44cb`, plan `docs/plans/CM2-PLACEICONS.md`, checks 1119/1119, 6 decals uploaded, status 126 ok; Studio readings queued). Full entry: `docs/archive/BACKLOG_DONE_2026-12-02_PLACEICONS.md`.
- [x] **CM2-ADVTILE Batch 5 art: Advent and Event tiles, computer menu tiles, snow caps** · M · done 2026-12-02 (code `43737cf`, plan `docs/plans/CM2-ADVTILE.md`, checks 1121/1121, 9 decals uploaded, status 135 ok; Studio readings queued). Full entry: `docs/archive/BACKLOG_DONE_2026-12-02_ADVTILE.md`.
- [x] **CM2-ADVART Advent calendar visual upgrade** · M · done 2026-12-02 (code `246d783`, plan `docs/plans/CM2-ADVART.md` incl. Amendment 1, checks 1124/1124, 1 decal uploaded, status 136 ok; Studio readings queued). Full entry: `docs/archive/BACKLOG_DONE_2026-12-02_ADVART.md`.
- [ ] **CM2-ONB4 Next goal in the HUD and an early unlock** · L · Depends: — (RC8 dropped 2026-12-02; owner order: right after CM2-NET1). Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-ONB5 Return hooks** · M · Depends: ONB4. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-ONB7 Other players visible** · M · Depends: ONB5. Full entry: `docs/BACKLOG_LATER.md`.

**Launch item 0g: tree netting machine (owner 2026-11-30, DECISION_LOG "tree netting machine"; target before the 2nd Advent, 2026-12-06)**: order above; pick order (owner 2026-12-02, second decision): NET1 second, NET3 and NET4 after DECO3, PEDS with the rest; each in CM2-RC10 if done by the freeze. Rules for all NET tasks: every sold tree is netted before loading; server authority over carry, netting and money; numbers from `GameConfig.Netting` (PROVISIONAL, DECISION_LOG); prompts ≤ 3 words with an icon or arrow (0f); player text through `Localization.lua` keys; the machine and its racks stand to the RIGHT of the receiving bays seen from the lot facing them (owner addendum 2) and keep the delivery lane, the bays and walkways clear at every lot level; Studio runs at once (core loop, saves, money); a core-loop change runs the full playtest; standard checks plus `lune run tools/check.luau` PASS.
- [x] **CM2-NET1 Manual netting machine and the net-before-car flow** · L (plan; save schema 26, carry state, core loop; ONB3 took schema 25) · Depends: — (the RC8 hold is lifted, owner 2026-12-02; straight to `main`). Status: **done 2026-12-02**: code `3e43d2d` on `main`, plan `docs/plans/CM2-NET1.md` incl. Amendments 1 and 2; headless 1147/1147; Studio full run 91/91, soak 8/8, steps 88 `NET_FLOW` and 89 `NET_REJOIN` PASS (`MachineBusy`, `NotNetted`, rejoin kept). Goal: a sold tree must go through the manual machine before it can be loaded. Accept:
    - (a) Orders carry `netStage`/`netMethod`; `CustomerOrderService.load` returns `NotNetted` for an un-netted order; schema 26 migrates open orders of older saves as netted (headless migration test with a schema-25 fixture).
    - (b) A manual machine (functional Part placeholder named for the CM2-NET2 art slot) stands right of the receiving bays per a new `Placement` entry; a MapLayout/keep-clear headless test proves it overlaps no bay, the delivery lane, the queue path or a walkway at every lot level from 0 to max.
    - (c) Carrying an un-netted order and holding "Net tree!" (`ManualPushSeconds` 2) nets it: the server checks carrier, reach and the machine lock (`MachineBusy` for a second tree, `OutOfReach` from afar); the carried tree turns into the netted look; the player loads it as today. Pickup trees show netted or un-netted.
    - (d) Reviews: `ReviewAllowanceSeconds` 15 subtracted from the pickup time of a netted order (floor 0), `expiresAt` extended by the same; headless tests: a fast netted load still gets 5 stars, no expiry caused by netting alone.
    - (e) Lot Worker: without a Netter it nets on its way to the car (existing saves keep auto-service); runner and `StudioTestService` load paths net first.
    - (f) A once-per-save hint (arrow over the machine plus "Net tree!") until the save's first netted order (save flag); ONB3's tutorial is not changed.
    - (g) Studio: full playtest PASS; manual flow sell → net → load PASS; `MachineBusy` and `NotNetted` seen; a rejoin with an open order keeps its net state.
    - (h) CM2-BROWSE (done 2026-12-02) keeps customers out of the placeholder `GameConfig.Customers.Npc.BrowseNettingZone` (lot frame minX 30, maxX 40, minZ 0, maxZ 10, inflated by `Clearance`; `NpcPath.browseKeepOut`): place the machine inside this box or move the box to the machine, and check it on mirrored plots (`NpcPath.toWorld`) and at every lot level; the browse keep-out test in `NpcPath_Test` must stay PASS.
- [ ] **CM2-NET2 Netting machine models** · MODEL · **Status: models done 2026-12-02 (a), (b), (c) incl. `Props/TreeNet`; (d) manual machine and `Props/TreeNet` wired and keep-clear tested by NET1 (2026-12-02, `3e43d2d`); the electric machine, racks and the Studio look check come with NET4 (contract in MODEL_INTEGRATION "Netting machine art")** · Depends: NET4 (NET1 done); the reviewer ticks NET2 once (d) passes: electric machine and racks placed by NET4 (manual machine and `Props/TreeNet` placed by NET1). Goal: our own models after the owner's photo (no copy; provenance recorded). Accept: (a) manual machine: galvanized steel funnel on a four-leg stand with a net roll and push handle (quality tier set by the plan); (b) electric machine: housing around the funnel, motor box, conveyor rollers, status lamp and LEDs, power cable, clearly better looking than the manual one; an input rack and an output rack, each with 5 visible tree slots; (c) a generic net overlay that wraps any species and size (tree squeezed narrower plus net strands), used by pickup, carried and rack trees; (d) everything placed right of the receiving bays at every lot level, keep-clear test PASS (delivery lane, bays, walkways); `art.luau verify` 0 pending 0 failed; Studio look check desktop and phone; part counts within the plan's budget.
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
- [ ] **CM2-RC10 Release before the ad** (owner 2026-12-02, DECISION_LOG "one release before the ad"; replaces CM2-RC9 and the RC8 publish; old RC9 text: `docs/archive/BACKLOG_DONE_2026-12-02_RC10PLAN.md`) · S (Studio runs and docs only) · Depends: CM2-ONB6WIN; time: starts at the code freeze Sun 2026-12-06 about 12:00 CET (hasseln stops picking then); whatever else is done and green on `main` goes in. Accept:
    - (a) On the cut SHA: standard checks, `lune run tools/check.luau`, `runPlaytest` full and soak PASS, `art.luau verify` 0 pending 0 failed, `git status --short src tests assets/art default.project.json` empty. A FAIL is fixed by about 16:00 CET or the failing task's commits are reverted by a new commit (never ONB6WIN, never a force-push), then the runs repeat.
    - (b) No Part placeholder live: NET1 only with the NET2 art; no decoration sold or placeable without its landed model.
    - (c) The planner files "PC-31 RC10 veröffentlichen" with the SHA and the steps of the dropped PC-30 (Studio restart, `git status` and docs-only diff check, B6b steps 1-4, Publish with "Restart servers for updates", version number), publish by about 17:00 CET, and the live checks: (1) "Being played by X – Join" teleports into that server (also from the "Join friend" pad; a slow teleport grants no own plot; "server full" shows an error); (2) two real clients: player 1 Saves → Duo → code, player 2 "Join friend" → keypad → lands on player 1's plot; (3) an account without a save plays after at most 2 taps; (6) icons and skins load (F9: no `[UiSkins] … failed`, or "all N skin pieces loaded" after "retrying in the background"); plus B6b step 6; optional (7): after 21:00 CET a new account gets the welcome gift once.
    - (d) RELEASE_CHECKLIST (the RC8 line replaced), the backlog header and "Für dich am PC" name the SHA; PROGRESS lists the tasks in it and those that ship after the ad.
    - (e) During the ad (to Thu 2026-12-10 08:59 CET) only hotfixes go live, no server restart without need.

**Launch item 0h: 20 decorations and the hot chocolate machine**: order in 0h above; intro and full entries in `docs/BACKLOG_LATER.md` (CM2-SLIM run 13, 2026-12-02; owner 2026-12-02: DECO1 and DECO3 now come before the RC10 freeze; the stub Depends here win).
- [ ] **CM2-DECO1 Cash decor shop and purchase** · L (plan; money, inventory, new remote action) · Depends: — (was RC9; owner order: after ONB7). No decoration is sold or placeable live without its landed model (planner 2026-12-02; the DECO1/DECO3 plans set the gate). Goal: the 9 new decorations can be bought for cash and land in the decor crate. Accept:
- [ ] **CM2-DECO3 Place decor from the crate** · L · Depends: DECO1, NET1. Full entry: `docs/BACKLOG_LATER.md`. Schema numbers shift by one (2026-12-02): NET1 = 26, DECO3 = 27, COCOA1 = 28 (DECISION_LOG had DECO3 26 / cocoa 27).
- [ ] **CM2-DECO2a/2b/2c Models for the 9 new decorations** · MODEL · **Status: DECO2a models done 2026-12-02 (`Decor/MarketGiftPile`, `MarketSnowyBench`, `MarketFirewoodStack`; Studio look check in DECO3's playtest); DECO2b models done 2026-12-03 (`Decor/MarketSkateSign`, `MarketSantaMailbox`, `MarketLanternRow`; Studio look check in DECO3's playtest); DECO2c models done 2026-12-03 (`Decor/MarketLightArch`, `MarketCarouselHorse`, `MarketChristmasPyramid`) = all 9 models done 2026-12-03; Studio look check in DECO3's playtest** · Depends: envelopes fixed in `docs/plans/CM2-DECO1.md` (planner ruling in that plan; no longer DECO3). Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-COCOA1 Hot chocolate vending machine** · L (plan; money, customer simulation, save schema 28) · Depends: DECO3. Goal: a placeable machine that sells cocoa to customers and draws a few more of them. Accept:
- [ ] **CM2-DECO2d Hot chocolate vending machine model** · MODEL · Depends: COCOA1 (art slot). Accept: as DECO2a, plus a lit front panel and a visible cup spot where the customer stands.
- [ ] **CM2-DECO4a/4b Models for the 11 existing decorations** · MODEL · Depends: DECO3. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-DECO4c Models for the 5 Frost decorations** · MODEL · Depends: DECO4b (pick order, before RADIO1). Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-RADIO1 HQ radio picks the music** · L · Depends: DECO4b (pick order). Full entry: `docs/BACKLOG_LATER.md`.
- [x] CM2-RADIO2 Radio and shelf model, done merged 2026-12-01, see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`

**Launch item 0i: HQ art upgrade** (owner 2026-12-01): HQART0–4 done; the common HQART rules and Accept: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`. Open: CM2-HQFX (stub below).
- [x] Item 0i done, one line each in the archive SLIM14: CM2-HQART0, HQART4, HQART3, HQART2, HQART1 (2026-12-01), CM2-KAWN.
- [ ] **CM2-HQFX Chimney smoke and warm interior light at the HQs** · M · Depends: pick order (was RC9). Full entry: `docs/BACKLOG_LATER.md`.

**Launch item 0d: vibe pass** (owner 2026-11-28 evening): done (VIBE1, VIBE2, VIBE2B–2D, VIBE3, VIBE3W, VIBE5, RAILSKIN, UISKIN, RC5FIX, HANG41, UIPOLISH, RC5, RC6; archive `docs/archive/BACKLOG_DONE_2026-11-29.md`), except:
- [ ] **CM2-VIBE4 Full UI redesign** · plans · Depends: UIP. Full entry: `docs/BACKLOG_LATER.md`.

- [ ] **CM2-49T Record the owner's phone time for line 14** (Danach of PC-12; next run: after CM2-G18S) · S (docs only, no plan, no Studio run) · Depends: PC-12. Goal: the reviewer writes a PROGRESS.md entry "line 14 phone time (owner hand-test)" with the owner's time, device and remarks from the chat, and a status line under line 14. Accept: (a) the PC-16 pick is already in DECISION_LOG (2026-11-28); if the owner reports in chat that the game is published, the reviewer adds that date to that entry in the same commit; (b) time ≤ 3:00 → line 14 ticked and Gate A closed in the status header; time > 3:00 → line 14 stays open and the `planner` adds an M fix task right after line 14 (shorten the slowest step the owner names; delivery ETA and customer arrival values from `GameConfig` in the plan), placed at item 1 of the "1st Advent launch list", right after CM2-SUPP.
N6. **Launch order with art wiring.** After each launch-order task one art task whose Depends are met runs (MODEL rule 4); the "1st Advent launch list" above sets the Gate B order (done steps and the old chain: archive).
   - Gate C (after item 1; target: in CM2-RC10, freeze Sun 2026-12-06 about 12:00 CET): deferred launch items first (CM2-BLIDX and CM2-CHECK moved to 0e by the owner 2026-11-29): 21 **CM2-G18** (ticked by 21b **CM2-G18S**, pulled forward to item 1) → **CM2-44** (PC-20 during its run) → **CM2-ARTREF** (21a CM2-UISCAN and CM2-13D are done); then 26a **CM2-35a** → 26b **CM2-35b** → 26c **CM2-35c** → 27 **CM2-32/33** → 27a **CM2-G9c** → 27b **CM2-G9d** → 28 **CM2-45b** → 29 **CM2-28** → 30 **CM2-45c** → 31 **CM2-50**; then "After launch": 25a **CM2-SPLIT-a** → 25b → 25c → 22b **CM2-UI-TPL** (template repo only) → 32–37.
   - CM2-SLIM before CM2-47 and CM2-48 (due rule) and whenever its due rule fires.
N7. **Owner actions outside a task**: the friends test (line 15, `docs/archive/FRIENDS_TEST.md`), unblocked since N3b passed; the Roblox group ID for line 18 (optional, the bonus stays hidden while it is 0); liked/disliked UI screenshots for line 22a (optional; CM2-UI needs no image uploads since 2026-11-26).

**Gate A — core loop and friends test (target 2026-11-26)**
1–13d, 14a, 15. [x] Done 2026-11-22 to 2026-11-26 (list and full lines: `docs/archive/BACKLOG_DONE_2026-11-29.md` and older archives).
   - Probe scope (planner decision 2026-11-25, standing): H4 runs skip the Roblox `TouchGui` and judge the rail overlap rule on its shown buttons, not the transparent `Rail` ScrollingFrame box; a real button overlap stays a violation.
14. [ ] **CM2-49 Short guided tutorial** · M · Depends: CM2-N2, CM2-40. Full entry: `docs/BACKLOG_LATER.md`.

**Gate B — Go/No-Go build (2026-11-28)**
16–18, 18f, 18g, 18a2, 18a3, 18a5–18a7, 22a1, 22a2, 22a3b, 22a3c, 23, 23a, 24, 25. [x] Done 2026-11-24 to 2026-11-28 (CM2-G9, G12 with PP and G12b, G11, FLICK, FAST, TUTHOOK, SUPQ, 14WR, LEAK22, HOOKSA, UI1, UI2, UI3D, UI3M, CM2-47, 47D2, 48, 50a; archives). Carried over: the group ID stays 0 (bonus hidden) until the owner supplies it.
18a. [ ] **CM2-SUP Supplier order panel as in the reference** · L · server and desktop client done (plan `docs/plans/CM2-SUP.md`); phone readings → 18a4 (b), (c), which ticks this line. Full Accept: archive.
18a1. [ ] **CM2-SUPC Queued client readings (CM2-SUP, A1, 45, GATEW, 14W)** · S · desktop PASS (a8b89ea); phone readings → 18a4, which ticks this line. Full Accept: archive.
18a4. [ ] **CM2-SUPP Phone and locale readings of the CM2-SUPC batch** · S · Depends: PC-14, 18a2, 18a3. Full entry: `docs/BACKLOG_LATER.md`.
19. [ ] **CM2-A1 Advent calendar** · L · server (schema 22, step 71) and desktop client done (plan `docs/plans/CM2-A1.md`); phone readings → 18a4 (d), which ticks this line. Full entry: archive "Archived by CM2-BLIDX".
20. [ ] **CM2-45 Event framework and 1st Advent event** · L · server (schema 23, step 72) and desktop client done (plan `docs/plans/CM2-45.md`); phone readings → 18a4 (e), which ticks this line. Full entry: archive.
21. [ ] **CM2-G18 Audio: HQ radio, music, effects, volume** (code done 2026-12-02, sounds pending owner pick + Studio; plan `docs/plans/CM2-G18.md`) · L (per-player volume is a new persisted profile field; `planner-high`) · Depends: CM2-40. Scope: effects and effects volume (music and its volume: CM2-MUSIC; the HQ radio: 0h CM2-RADIO1). Goal and Accept: plan `docs/plans/CM2-G18.md` (the old entry text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`).
    - Planner 2026-12-02: step 0 found only Notice; the effect IDs wait for the owner's pick (PC-24); the IDs and the Studio steps go to CM2-G18S, which ticks this line.
21a. [x] CM2-UISCAN Clear the 9 pre-existing `ui_scan` hits, done 2026-12-02 (plan `docs/plans/CM2-UISCAN.md`), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`
21b. [ ] **CM2-G18S Effect sound IDs from the owner's pick** (planner 2026-12-02, hasseln; not in RC8, owner 2026-12-02; after CM2-STORMWIND in "the rest", in CM2-RC10 if done by the freeze; its Studio steps run in the Studio batch) · S (no plan; config, doc rows, one test table) · Depends: PC-24, CM2-G18 code (`main` 2a540a8). Steps: put the owner's IDs into `GameConfig.SoundEffects.SoundIds` (keys `Cash`, `Error`, plus `Notice = 17208361335` unless the owner rejects it); in `docs/AUDIO.md` add one row per key in the table format above it (title, creator, type, seconds, licence, verified) and change the "pending owner pick" heading and paragraph to the shipped state; in `tests/studio/Cases/GameConfig_Test.lua` (CM2-G18 block, `local approved`) list the same key → ID pairs and update the step-0 comment; the playtester verifies each ID in Studio Edit (GetProductInfo `AssetTypeId == 3`, PreloadAsync loads, 0.1–3 s) and then runs playtest steps 1-8 of `docs/plans/CM2-G18.md`. Accept: every shipped ID has a verified `docs/AUDIO.md` row; GameConfig test and check PASS; G18 Studio steps 1-8 PASS, recorded in PROGRESS; then tick CM2-G18 and remove its "Studio-Test ausstehend" entry.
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

**Gate C — December scope by Sun 2026-12-06, in CM2-RC10** (owner 2026-12-02, second decision; 12-13 briefly): notes and full entries in `docs/BACKLOG_LATER.md` (CM2-SLIM run 13, 2026-12-02).
26a. [ ] **CM2-35a Lot appeal and server sales stats** · L · Depends: CM2-N2 (RC8 hold lifted 2026-12-02). Full entry: `docs/BACKLOG_LATER.md`.
26b. [ ] **CM2-35b Analytics tab** · M · Depends: 35a, LMTABS. Full entry: `docs/BACKLOG_LATER.md`.
26c. [ ] **CM2-35c Decor appeal, sightseers and tips** · L · Depends: 35a, 35b, DECO3. Full entry: `docs/BACKLOG_LATER.md`.
27. [ ] **CM2-32/33 Decor catalog, layout mode and stock zones** · L · Depends: CM2-35c. Full entry: `docs/BACKLOG_LATER.md`.
27a. [ ] **CM2-G9c Lot Manager at the HQ computer** · L · Depends: G9a, G9b. Full entry: `docs/BACKLOG_LATER.md`.
27b. [ ] **CM2-G9d HQ unlock content** · L + MODEL · Depends: G9a, G9b. Full entry: `docs/BACKLOG_LATER.md`.
28. [x] **CM2-45b 2nd Advent event content** · M · done 2026-12-02 (code `0a5e4de`, plan `docs/plans/CM2-45b.md`, checks 1117/1117, Studio 72 and 72b PASS; screenshot queued; ships in CM2-RC10). Full entry: `docs/BACKLOG_LATER.md`.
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
Open: PC-24, PC-28, PC-12, PC-14, PC-1, PC-29 (default 25 ships), PC-20, the Roblox group ID (line 18, optional), friends-test players (line 15), liked/disliked UI screenshots in `docs/art/ui-reference/` (22a, optional); the video/trailer idea waits for owner OK. Resolved PC entries: "Für den Owner am PC", `Erledigt`.

## Milestone gates
- P0: tools, unit tests, safe persistence and network foundation.
- P1: order -> delivery -> display -> NPC checkout -> rejoin playable in Studio.
- P2: realistic demand, customer behavior and staff automation.
- P3: upgrade/decor/quests/analytics implemented and persisted.
- P4: shared company, UI, input and localization verified.
- P5: original art polish, seasonal event, security and QA; no release without approval.
