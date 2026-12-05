# Claude Code — development backlog
Updated: 2026-12-05 (CM2-SLIM run 21: done text, older header lines, the PASS evidence of "Studio-Test ausstehend" and the done steps of Launch order items 1, 2, 2a and 2b to `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`; full entries of CM2-DECORPLACE, CM2-LAYOUT5 and CM2-PLACEGHOST to `docs/archive/BACKLOG_OPEN_2026-12-05_SLIM21.md`, stubs here). Earlier updates: those archives, git history, archive SLIM19.
**hasseln picks from `docs/BACKLOG_INDEX.md`** and then reads only the chosen task's entry (`grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md`; a stub line here ending "Full entry: `docs/BACKLOG_LATER.md`" means the full entry is there). Index rule: "How to work".
Für dich am PC: **Open PC entries, in this order (section below):** PC-12 (tutorial time on the phone with the CM2-TUT5 tutorial, now on `main`; owner 2026-12-05), PC-14 (tablet in the Studio emulator, during the run that picks CM2-UIP), PC-1 (reference screenshots), PC-29 (25 decorations; answer only if no), PC-32 (notification text and Open Cloud key), PC-46 (optional ChatGPT badge picture, by Sun 10:00 for RC10); **after the RC10 publish (Sun 2026-12-06 ~17:00 CET):** PC-41 (BreakCampfire upload as version 3) and PC-42 (upload of the 4 special-tree models), PC-44 (9 premium-decor developer products for CM2-DECORECON-b; not urgent, before that post-ad update), PC-50 (upload of the 9 premium-decor models from `wip/CM2-DECORECON-b`; you at the PC). **Not tonight:** PC-48 (Open Cloud key, private test place and your OK for test uploads there; CM2-WF-HEADLESS step 2), PC-49 (decision only: OpenAI image API script on your own account and billing). **At the RC10 publish you change 7 Robux prices in the Creator Hub (CM2-PRICES; never before, the live RC7 would show wrong prices): steps in CM2-RC10 (c).** PC-33, PC-36, PC-39, PC-43 and PC-45 are done (Erledigt). **Release plan:** your ad runs Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET; code freeze Sun ~12:00 CET; you publish CM2-RC10 from the one Studio place by about 17:00 CET with "Restart servers for updates" (RELEASE_CHECKLIST B6b; only while `git status --short src tests assets/art default.project.json` is empty); not green at the freeze ships after the ad, during the ad only hotfixes. Details: Gate C, CM2-RC10 and DECISION_LOG "one release before the ad"; Hub steps B7. Full wording of this line: archive SLIM21.
Status: **launched, public (16+) since 2026-11-29**: live version 320 = RC7 `8033c74` (place 92354134900807, universe 10777859950; DECISION_LOG 2026-11-29 "Released"); the duplicate universe 10779671861 is private. Every task lands on `main` as an update the owner publishes per RELEASE_CHECKLIST B6b. Binding order = "Launch order"; pick order = the index.
- Open in Gate A: only line 14 (phone time: PC-12 → CM2-49T). Open PC entries: the section below, in its order. Done PC entries: "Erledigt" below.
- **Release process (owner 2026-11-29):** exactly one Studio experience (place 92354134900807); the owner publishes it after the B6b checks; no release files, no `release.project.json` publish, no worktrees. Test code from `default.project.json` is inert live (code reading, DECISION_LOG 2026-11-29). While the owner runs B6b, agents leave the working tree alone (no checkout, reset or stash).
- **Next run** (planner, CM2-SLIM run 21, 2026-12-05): hasseln step 1 checks the open PC entries, then picks from `docs/BACKLOG_INDEX.md` (rows 1-3 CM2-DECORPLACE, CM2-LAYOUT5, CM2-PLACEGHOST: code on their `wip/` branches, Studio batch on `test/batch4`; then CM2-49T after PC-12, CM2-UIP after PC-14, CM2-ARTREF after PC-1, CM2-50); **at the code freeze Sun 2026-12-06 about 12:00 CET hasseln stops picking and runs CM2-RC10**; after the publish and the ad: Launch order items 1 (end) and 3. A task not done and green by the freeze stays on `wip/<ID>`. Parallel code sessions: disjoint files, next free schema 33. Previous wording: archive SLIM21.
- Owner decisions in force: reduced launch scope per Go/No-Go (2026-11-28); no Swarve pack in the game, it stays an optional template add-on 22b (2026-11-26); FPS measurements and captures gate no tick (2026-11-25).
- Hygiene: CM2-SLIM runs moved older done text and the entries of later tasks to `docs/archive/` and `docs/BACKLOG_LATER.md` (RC9 there means CM2-RC10; the stub Depends here win). GitHub issues stay open until the owner closes them.

## Für den Owner am PC
Blockers only the owner can resolve (Studio, Rojo plugin, access, tools, decisions). The `planner` writes them during `hasseln` in the format of `.claude/skills/hasseln/SKILL.md`; the next run checks each `Prüfen` first, then starts its `Danach` task.

### PC-12 Tutorial auf dem Telefon selbst spielen und die Zeit stoppen (CM2-49, Zeile 14)
- Status: offen; CM2-TUT5 ist seit 2026-12-05 auf `main` (Merge c124120, Studio-Batch PASS ohne Zeit und ohne Telefon), du stoppst also das neue, einfachere Tutorial (Owner 2026-12-05 ~01:45). Das Telefon-Studio-Gerät oder dein echtes Telefon, auf dem RC10 live ist, nach dem Publish; vorher mit dem Studio-Gerät möglich.
- Art: studio
- Problem: Gate A hängt nur noch an der Spielerzeit von Zeile 14 („ein neuer Spielstand schafft das Tutorial auf dem Telefon-Simulator in unter 3 Minuten“), die nur ein Mensch messen kann (alle Funktionsschritte PASS). In der Go/No-Go-Zusammenfassung (CM2-50a) als „out“ geführt; die Zeit schließt Gate A nachträglich. Seit CM2-ONB3 (auf `main`) beginnt das Tutorial mit Starter-Bäumen; gemessen wird mit `main`.
- Deine Schritte:
  1. Roblox Studio mit dem Projekt-Place öffnen, genau ein Rojo verbinden (Port 34872; ein `rojo.exe`, `rojo serve default.project.json`), `main` aktuell.
  2. Test → Device: „iPhone 7“ (oder ein anderes Telefon) wählen, dann Play.
  3. Im Spielstand-Menü einen neuen Spielstand anlegen (Solo); in dem Moment eine Stoppuhr starten.
  4. Das Tutorial den Hinweisen nach spielen (mit CM2-TUT5: zum Computer, Bäume bestellen, abholen, aufstellen, Kunden an der Kasse bedienen, Baum netzen, Geld bekommen). Stoppen, wenn der Hinweis verschwindet (Tutorial fertig).
  5. Im Chat schreiben: „PC-12: <Minuten:Sekunden>“ (z. B. „PC-12: 2:40“), dazu, falls etwas hakte, einen Satz. Den Test-Spielstand danach löschen.
  6. Play beenden und Test → Device wieder auf kein Gerät (Desktop) stellen.
- Prüfen: der Owner hat im Chat „PC-12: <Zeit>“ geschrieben, oder PROGRESS.md enthält die Owner-Zeit für Zeile 14.
- Blockiert: 14 CM2-49 (über CM2-49T)
- Danach: CM2-49T (docs only, braucht kein Studio; CM2-TUT5 ist auf `main`, die Zeit gilt dem neuen Tutorial)
- WIP-Branch: none
- Seit: 2026-11-26, hasseln

### PC-14 Tablet-Gerät im Studio-Emulator wählen, wenn der Chat danach fragt (CM2-UIP)
- Status: offen
- Art: studio
- Problem: Das Roblox-Studio-MCP kann den Geräte-Emulator nicht umstellen; die Tablet-Ablesung von 22a4 CM2-UIP ist deshalb BLOCKED; 22a, 22a4 und CM2-VIBE4 bleiben offen. Eingeengt 2026-12-03: deine Prüfung am echten Handy auf dem Live-Build RC7 `8033c74` („Auf dem Handy passt alles“, PROGRESS 2026-12-03) deckt den Telefon-Teil ab; was RC7 nicht enthält, und die deutsche Sprache prüfst du nach dem RC10-Publish am Handy (Live-Check (8) in PC-31).
- Deine Schritte:
  1. Während des Laufs, der CM2-UIP aufnimmt, am PC bleiben (Studio offen, genau ein Rojo verbunden, Port 34872) und im Chat „PC-14 bereit“ schreiben.
  2. Wenn der Chat „CM2-UIP Tablet“ meldet: Test → Device ein Tablet wählen (z. B. „iPad“), dann im Chat „PC-14 Tablet gesetzt“ schreiben.
  3. Wenn der Chat „PC-14 Desktop“ meldet: Device wieder auf kein Gerät stellen.
  4. Studio die ganze Zeit maximiert und sichtbar lassen.
- Prüfen: der Owner hat „PC-14 bereit“ geschrieben; der Playtester liest in Play die Client-`workspace.CurrentCamera.ViewportSize` des Tablets und schreibt sie in PROGRESS.md.
- Blockiert: 22a4 CM2-UIP (Tablet-Teil; darüber die Haken von 22a und CM2-VIBE4)
- Danach: 22a4 CM2-UIP (Reihenfolge: Index)
- WIP-Branch: none
- Seit: 2026-11-27, hasseln (eingeengt 2026-12-03)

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
- Danach: CM2-ARTREF (Gate C; Pick-Reihenfolge nach CM2-UIP, vor dem Freeze). Alle 41 Modelle sind schon importiert (N5); eine Abweichung, die ARTREF findet, wird eine MODEL-Nacharbeit mit erneutem Upload nach dem Freeze (Planner 2026-11-24).
- WIP-Branch: none
- Seit: 2026-11-22, hasseln (Owner-Gespräch)

### PC-29 20 oder 25 Dekorationen: Frost-Paket des 2. Advents bestätigen (CM2-45b)
- Status: offen
- Art: entscheidung
- Problem: Der Event-Shop des 2. Advents (6.-13.12.) verkauft das „Frost-Paket“ ($2.000, einmal pro Spielstand): 5 neue Frost-Dekos, je 3. Das hebt die Zahl der Dekorationen von 20 auf 25 (DECISION_LOG „2nd Advent event content“, R1). Dein „20 Dekorationen“ zählte die 5 Kerzenlicht-Items des 1. Advents als Event-Deko.
- Deine Schritte:
  1. Nichts tun, wenn 25 Dekorationen in Ordnung sind (Standard, geht in CM2-RC10 live).
  2. Sonst im Chat schreiben: „PC-29: nein“. Dann bekommt das Paket stattdessen 5 der 9 geplanten Deko-Shop-Items (`MarketGiftPile`, `MarketSnowyBench`, `MarketFirewoodStack`, `MarketSkateSign`, `MarketSantaMailbox`); geändert werden nur `EventConfig`, 5 Textschlüssel und die Test-Konstanten.
- Prüfen: der Owner hat „PC-29: nein“ geschrieben, oder CM2-RC10 ist veröffentlicht (dann gilt der Standard).
- Blockiert: nichts (CM2-RC10 wird nicht blockiert; ohne Antwort gilt der Standard)
- Danach: bei „nein“ ein S-Task für den Austausch der 5 Ids (vor dem RC10-Freeze, wenn möglich); sonst nichts (CM2-DECO4c ist erledigt, die 25 Dekorationen gehen mit CM2-RC10 live)
- WIP-Branch: none
- Seit: 2026-12-02, reviewer (CM2-45b)

### PC-32 Benachrichtigungstext und Open-Cloud-Schlüssel für Erlebnis-Benachrichtigungen anlegen (CM2-ONB5)
- Status: offen
- Art: zugriff
- Problem: CM2-ONB5 zeigt nach dem ersten Verkauf nur die Anmeldung (Opt-in) für Erlebnis-Benachrichtigungen; echte Push-Nachrichten brauchen einen Benachrichtigungstext im Creator Hub und einen Open-Cloud-API-Schlüssel, die nur du anlegen kannst.
- Deine Schritte:
  1. Im Creator Hub beim Erlebnis unter Engagement → Benachrichtigungen einen Benachrichtigungstext (Notification String) anlegen, z. B. „Dein Weihnachtsbaum-Dorf wartet!“ (kurz, ohne Druck).
  2. Im Creator Hub einen Open-Cloud-API-Schlüssel für diese Erlebnis anlegen (Recht: Benachrichtigungen senden), nicht ins Repository schreiben.
  3. Im Chat schreiben „PC-32 erledigt“ (Schlüssel nicht in den Chat; der Planer sagt dann, wo er sicher hinkommt).
- Prüfen: der Owner hat im Chat „PC-32 erledigt“ geschrieben.
- Blockiert: nichts (CM2-ONB5 ist fertig; nur das spätere Senden wartet)
- Danach: CM2-NOTIFY (`later`, nach der Werbung: Senden der Erlebnis-Benachrichtigung über Open Cloud; der Schlüssel kommt in den Secrets-Speicher des Erlebnisses, nie ins Repository)
- WIP-Branch: none
- Seit: 2026-12-03, reviewer (CM2-ONB5)

### PC-41 Lagerfeuer mit viertem Sitz hochladen, Version 3 (CM2-BREAKART2 L1)
- Status: offen
- Art: zugriff
- Problem: Der zweite Holzhocker am Pausen-Lagerfeuer (damit der Netter sitzt) ist als Quelle fertig auf `main` (`aad3814`); Uploads machst du in Batches, die Agenten führen sie nicht aus (DECISION_LOG 2026-12-03 „art uploads run by the owner in batches“). Erst nach dem RC10-Publish, damit RC10 unverändert bleibt.
- Deine Schritte:
  1. Nach dem RC10-Publish (So 2026-12-06 ab ~17:00 CET) PowerShell öffnen.
  2. Diese Zeile einfügen und ausführen (legt den Arbeitsordner `.claude\worktrees\breakart2` auf dem neuen Zweig `wip/CM2-BREAKART2` von `main` an und lädt hoch; der Upload erhöht die Version selbst von 2 auf 3, nichts von Hand ändern):
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add -b wip/CM2-BREAKART2 .claude\worktrees\breakart2 main; cd .claude\worktrees\breakart2; lune run tools/art/art.luau build Props/BreakCampfire`
  3. Im Chat schreiben: „PC-41 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: im Ordner `.claude/worktrees/breakart2` (Zweig `wip/CM2-BREAKART2`) steht in `assets/art/source/Props/BreakCampfire/asset.json` `"version": 3` mit einem `uploadedAt` nach 2026-12-06T12:00Z, und `git status` zeigt `assets/art/rbxm/Props/BreakCampfire.rbxm` geändert.
- Blockiert: CM2-BREAKART2 (L1, danach L2 und L3)
- Danach: CM2-BREAKART2: der Reviewer committet `.rbxm` und `upload`-Block auf `wip/CM2-BREAKART2` (`art.luau verify` 0 pending, 0 failed) und pusht; dann L2 (MODEL_INTEGRATION-Zeile) und L3 (Studio-Schritt 45); Merge in `main` nach der Werbung (Launch order Punkt 3, Schritt 5)
- WIP-Branch: wip/CM2-BREAKART2 (legt Schritt 2 an, von `main`)
- Seit: 2026-12-04, planner

### PC-42 Vier Sonderbaum-Modelle hochladen (CM2-FIRSMALL-B L1)
- Status: offen
- Art: zugriff
- Problem: Small und Medium der zwei Sonderbäume (Frostcrown Fir, Hollyberry Spruce) liegen fertig als Quelle auf `wip/CM2-FIRSMALL-B` (`1cf3b83`); den Upload führen die Agenten nicht aus (wie PC-33). Erst nach dem RC10-Publish; die Modelle gehen mit CM2-V2-SPT live.
- Deine Schritte:
  1. Nach dem RC10-Publish (So 2026-12-06 ab ~17:00 CET) PowerShell öffnen.
  2. Diese Zeile einfügen und ausführen:
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\firsmall-b wip/CM2-FIRSMALL-B; cd .claude\worktrees\firsmall-b; foreach ($a in "FrostcrownFir","HollyberrySpruce") { foreach ($g in "Small","Medium") { lune run tools/art/art.luau build "Trees/$a/$g" } }`
     Meldet Git, dass `wip/CM2-FIRSMALL-B` schon in einem anderen Ordner ausgecheckt ist: statt `git worktree add …` mit `cd` in den genannten Ordner wechseln und nur die `foreach`-Schleife ausführen.
  3. Im Chat schreiben: „PC-42 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: auf `wip/CM2-FIRSMALL-B` existieren die 4 Dateien `assets/art/rbxm/Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium}.rbxm`, und jede der 4 `asset.json` hat einen `upload`-Block mit `modelAssetId`.
- Blockiert: CM2-FIRSMALL-B (L1; L2 wartet ohnehin auf CM2-V2-SPT)
- Danach: CM2-FIRSMALL-B L1: der Reviewer führt `art.luau verify` aus (141 integrated, 0 pending), committet `chore: upload special tree Small/Medium models (CM2-FIRSMALL-B)` auf dem Zweig und pusht; L2 (Merge) mit CM2-V2-SPT (Launch order Punkt 3, Schritt 4)
- WIP-Branch: wip/CM2-FIRSMALL-B @ 1cf3b83
- Seit: 2026-12-04, planner

### PC-44 9 Entwicklerprodukte Premium-Deko anlegen (CM2-DECORECON-b)
- Status: offen (nicht eilig: nach dem RC10-Publish, vor dem Update mit CM2-DECORECON-b)
- Art: zugriff
- Problem: Die 9 Robux-Dekorationen (DECISION_LOG 2026-12-04 „decor economy rework“) brauchen je ein Entwicklerprodukt. Bezahlte Produkte legst nur du an und schaltest sie frei; ohne IDs bleiben sie im Spiel „Coming soon“ und werden nie angeboten.
- Deine Schritte:
  1. create.roblox.com öffnen → Creator Hub → Creations → „Christmas Tree Village“ → Monetization → Developer Products.
  2. Für jede Zeile „Create a Developer Product“; Name und Preis genau so; Beschreibung bei allen: `A premium decoration that brings lots of customers.`; Bild optional. Speichern.

     | Name | Preis (Robux) | Schlüssel |
     |---|---|---|
     | Lantern Boardwalk | 49 | DecorLanternBoardwalk |
     | Classic Farm Truck | 75 | DecorFarmTruck |
     | Giant Snow Globe | 79 | DecorSnowGlobe |
     | Workshop Elf | 79 | DecorWorkshopElf |
     | Toy Train Loop | 99 | DecorToyTrain |
     | Snow Maker | 99 | DecorSnowMaker |
     | Father Christmas | 99 | DecorFatherChristmas |
     | Photo Corner | 129 | DecorPhotoCorner |
     | Village Express Train | 149 | DecorVillageExpress |
  3. Bei jedem neuen Produkt die **Product ID** kopieren (lange Zahl).
  4. Im Chat schreiben: „PC-44:“ und die 9 Paare `Schlüssel = ID`.
  - Alternative: du bestätigst jedes der 9 Produkte einzeln direkt im hasseln-Chat (Name und Preis wie oben); ohne deine Bestätigung pro Produkt legt kein Agent eines an.
- Prüfen: 9 Zahlen mit 9 bis 12 Ziffern, jede einem Schlüssel zugeordnet; nach dem Einbau liefert `MarketplaceService:GetProductInfo(<ID>, Enum.InfoType.Product)` im Studio Name und `PriceInRobux` der Tabelle.
- Blockiert: CM2-DECORECON-ID und damit den Live-Verkauf der Robux-Deko (CM2-DECORECON-b läuft ohne IDs; alles bleibt „Coming soon“)
- Danach: CM2-DECORECON-ID (die 9 Zeilen in `CREATED_IDS` von `src/shared/ShopConfig.lua`, Studio-Smoke plus Schritt 51c), dann dein Live-Testkauf eines Teils (es liegt genau einmal in der Deko-Kiste)
- WIP-Branch: none
- Seit: 2026-12-04, planner

### PC-46 Optional: ChatGPT-Bild für das „+X% customers“-Abzeichen (CM2-DECORBADGE-ART)
- Status: offen (optional; das Spiel zeigt ohne Bild das goldene Code-Abzeichen von CM2-DECORBADGE)
- Art: sonstiges
- Problem: Du willst das „+8% customers“-Abzeichen noch schöner; ein eigenes Bild von dir ersetzt dann die goldene Pille, die Zahl schreibt weiter das Spiel.
- Deine Schritte:
  1. Den alten Icon-Chat (Batch 1-13) in ChatGPT öffnen (sonst zuerst den Stil-Prompt aus `docs/art/OWNER_ADVENT_DECOR_PROMPTS.md` schicken und auf „ready“ warten).
  2. Den Prompt von **Batch 14** aus `docs/art/OWNER_UI_PROMPTS.md` als einen Block schicken (Englisch, unverändert).
  3. Prüfen: **kein Text, keine Zahl, kein %-Zeichen, kein Personen-Symbol** im Bild; die Mitte der Pille ist leer; Hintergrund transparent. Sonst: „Redo, keep everything else identical“.
  4. Als PNG mit transparentem Hintergrund in `C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market\assets\ui\raw\` speichern; Name egal (der Agent benennt es in `icon_sheet_14.png` um).
  5. Im Chat schreiben: „PC-46: Batch 14 liegt in assets/ui/raw“. Nach dem Zuschneiden schickt dir der Chat den Upload-Befehl (`lune run tools/ui/ui_assets.luau upload; lune run tools/ui/ui_assets.luau status`, wie bei Batch 13), den du ausführst.
  - Abgabe für das Release So 2026-12-06: bis **So 10:00**; später kommt es mit dem ersten Update nach der Werbung.
- Prüfen: eine neue PNG (1536×1024, transparent) in `assets/ui/raw/` (untracked), oder `icon_sheet_14.png` dort.
- Blockiert: none (CM2-DECORBADGE läuft ohne Bild)
- Danach: CM2-DECORBADGE-ART (zuschneiden, dein Upload, `generate`, Studio-Blick)
- WIP-Branch: none
- Seit: 2026-12-05, planner

### PC-48 Open-Cloud-Schlüssel und privater Test-Place für headless Tests (CM2-WF-HEADLESS Schritt 2)
- Status: offen (nicht heute Nacht; nach dem RC10-Publish)
- Art: zugriff
- Problem: Damit die reinen Logik-Tests (Geld, Inventar, Lager, Speicherstände) ohne den langen Studio-Lauf laufen, braucht es einen eigenen privaten Test-Place und einen API-Schlüssel. Außerdem entscheidest du, ob Agenten Test-Builds auf diesen privaten Place hochladen dürfen; das ist kein Veröffentlichen des Spiels (der Live-Place bleibt unberührt), berührt aber die Regel „keine Veröffentlichung ohne dich“.
- Deine Schritte:
  1. Entscheiden und im Chat schreiben: „PC-48: Test-Uploads auf privaten Test-Place: ja“ oder „nein“. Bei nein bist du fertig (Schritt 2 prüft dann nur den lokalen Weg ohne Upload).
  2. Bei ja: create.roblox.com → Creations → ein neues Erlebnis „CM2 Test“ anlegen, privat lassen, nie öffentlich schalten; Universe-ID und Place-ID notieren.
  3. Creator Hub → Open Cloud → API Keys → „Create API Key“, Name `cm2-luau-test`; Berechtigungen nur für das Erlebnis „CM2 Test“: Luau Execution (luau-execution-sessions, write) und Place-Upload (universe-places, write); Ablauf 90 Tage.
  4. Den Schlüssel **nicht** in den Chat und nicht ins Repo. Als Windows-Benutzervariable `ROBLOX_OPEN_CLOUD_API_KEY` speichern (Einstellungen → „Umgebungsvariablen“), danach Claude Code neu starten.
  5. Im Chat schreiben: „PC-48: Universe <ID>, Place <ID>, Schlüssel gesetzt“.
- Prüfen: zwei Zahlen im Chat; `echo $ROBLOX_OPEN_CLOUD_API_KEY | wc -c` in der Shell ist größer als 1 (der Wert selbst wird nie ausgegeben).
- Blockiert: CM2-WF-HEADLESS Schritt 2 (Schritt 1 läuft ohne dich)
- Danach: CM2-WF-HEADLESS Schritt 2
- WIP-Branch: none
- Seit: 2026-12-05, planner

### PC-49 Entscheidung: Skript für die OpenAI-Bild-API statt ChatGPT-Sprite-Sheets (CM2-WF-UIART)
- Status: offen (nicht heute Nacht; nur eine Entscheidung, kein Agent baut vorher etwas)
- Art: entscheidung
- Problem: Die Recherche schlägt ein Repo-Skript vor, das jedes UI-Bild einzeln über die OpenAI-Bild-API erzeugt (transparenter Hintergrund, festes Stil-Präfix, Herkunft gespeichert), statt Sprite-Sheets aus ChatGPT von Hand zu schneiden. Das braucht dein eigenes OpenAI-API-Konto mit Abrechnung (jedes Bild kostet Geld).
- Deine Schritte:
  1. Entscheiden und im Chat schreiben: „PC-49: ja“ oder „PC-49: nein“. Bei nein bleibt es beim ChatGPT-Weg mit `docs/art/OWNER_UI_PROMPTS.md`.
  2. Bei ja: ein OpenAI-API-Konto mit Abrechnung anlegen; den Schlüssel nie in den Chat oder ins Repo (er kommt wie bei PC-48 in eine Umgebungsvariable, Name im späteren Task).
- Prüfen: deine Antwort im Chat.
- Blockiert: none (der ChatGPT-Weg läuft weiter)
- Danach: bei ja legt der planner eine Aufgabe für das Skript an; bei nein nichts.
- WIP-Branch: none
- Seit: 2026-12-05, planner

### PC-50 Neun Premium-Deko-Modelle hochladen (CM2-DECORECON-m L1)
- Status: offen (erst nach dem RC10-Publish; du musst am PC sein)
- Art: zugriff
- Problem: Die 9 Robux-Dekorationen liegen fertig als Quelle auf `wip/CM2-DECORECON-b` (nicht auf `main`; m1 `f77fbcf`, m2 `4ce3120`, m3 `b1af231`); Uploads machst du in Batches, die Agenten führen sie nicht aus (DECISION_LOG 2026-12-03 „art uploads run by the owner in batches“). Erst nach dem RC10-Publish; die Modelle gehen mit CM2-DECORECON-b nach der Werbung live.
- Deine Schritte:
  1. Nach dem RC10-Publish (So 2026-12-06 ab ~17:00 CET) PowerShell öffnen.
  2. Diese Zeile einfügen und ausführen:
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\decorecon-b wip/CM2-DECORECON-b; cd .claude\worktrees\decorecon-b; foreach ($d in "LanternBoardwalk","FarmTruck","SnowGlobe","WorkshopElf","ToyTrain","SnowMaker","FatherChristmas","PhotoCorner","VillageExpress") { lune run tools/art/art.luau build "Decor/Decor$d" }`
     Meldet Git, dass `wip/CM2-DECORECON-b` schon in einem anderen Ordner ausgecheckt ist: statt `git worktree add …` mit `cd` in den genannten Ordner wechseln und nur die `foreach`-Schleife ausführen.
  3. Im Chat schreiben: „PC-50 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: auf `wip/CM2-DECORECON-b` existieren die 9 Dateien `assets/art/rbxm/Decor/Decor*.rbxm`, und jede der 9 `asset.json` hat einen `upload`-Block mit `modelAssetId` und `"version": 2`.
- Blockiert: CM2-DECORECON-m L1, danach CM2-DECORECON-b Studio-Schritt 51c
- Danach: der Reviewer führt `art.luau verify` aus (0 pending, 0 failed), committet `.rbxm` und `upload`-Blöcke auf dem Zweig, trägt die Asset-IDs in MODEL_INTEGRATION ein und pusht; Merge in `main` mit CM2-DECORECON-b (Launch order Punkt 3, Schritt 1b)
- WIP-Branch: wip/CM2-DECORECON-b
- Seit: 2026-12-05, planner

#### Erledigt

- PC-39 (2026-12-05), PC-45 (2026-12-05), PC-43 (2026-12-04), PC-33 to PC-40 (2026-12-03), PC-24, PC-28, PC-20, PC-30, PC-22, PC-27, PC-26, PC-25, PC-15, PC-23, PC-21, PC-18, PC-19, PC-2 to PC-11, PC-13, PC-16, PC-17 are resolved or obsolete; their lines and text: archives `BACKLOG_DONE_2026-12-04_to_2026-12-05.md`, SLIM19, SLIM18, `BACKLOG_DONE_2026-12-03_FEEDBACK.md`, SLIM15, SLIM13 and older.


## Studio-Test ausstehend
Queue of tasks whose Studio playtest is deferred to the next batch run (skill `cm2-task`, step 3). The reviewer adds entries and removes each one after its batch steps pass. "(PC-22)" marks desktop readings (viewport 1564x730, runnable); phone steps ("RC10 phone") go to the owner's real-phone check (8) of CM2-RC10 after the publish (owner 2026-12-03); World screenshots stay BLOCKED (`screen_capture` renders the 3D world black); UI readings work. PASS evidence and the full intro: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`, `_SLIM14.md`, `_SLIM15.md` and PROGRESS.

- **CM2-STORMPLUS, CM2-DECORBADGE and CM2-PLACEBAR-CLOSE residual** (ticked 2026-12-05): in the CM2-RC10 live check (8): (a) STORMPLUS owner look check: haze and flakes were not visible in the tool's screenshots; the far lot (~80 studs) stays readable, the road is hazy, flakes denser and slanted, wind louder but the music audible, effects volume 0 mutes it; (b) phone frame time during a storm (CPU and GPU <= 33 ms); FAIL: hotfix to the old values `SnowRate` 120, `LightSnowRate` 25, `MaxParticles` 900, `AtmosphereMaxDensity` 0.48; (c) the quality 7+ emitter rate 300 is covered only headless; (d) DECORBADGE cosmetic: at 120 px cells the text wraps to 2 lines and "customers" touches the plate edge; (e) N/A (archive SLIM21); (f) follow-up candidate: the "1 trees waiting" plural.
- **CM2-TUT5 and CM2-CHECKOUTCARRY residual** (ticked 2026-12-05; batch2 rendered no frames: no screenshots, no real clicks): open, in the CM2-RC10 live check (8) and the next Studio batch with rendering: (a) TUT5 phone run <= 3:00 on a fresh save (owner, real phone; PC-12 then 49T record it); (b) TUT5 OBSERVATION: the goal card stayed hidden 12 s after Done and showed only after `goalcard settle`; it may be the missing render frames or a real bug: owner check that the goal card appears after the tutorial ends, re-check in the next batch with rendering; (c) TUT5 and CHECKOUTCARRY screenshots (tutorial pointer and trail, the tree in hand, the counter spot) in the next rendering batch; (d) CHECKOUTCARRY look: the sold tree appears in the hand and, with full hands or a Cashier, next to the counter; (e) flake note: runner step 41 failed once in a separate setup pass ("visit:281 not CheckingOut within 15 s (Queued)") and passed in 4 other runs; watch it like step 37, no task filed.
- **Post-ad wip branches** (not on `main`; after RC10 in the merge order of Launch order item 3, which names each branch and SHA; each merge needs its Studio test before the push to `main`): CM2-GAMEPAD plan steps GP1-GP4 plus the check that the hint positions (they add `GetGuiInset()`) sit right; CM2-G9d-b step 104 and CM2-32/33b step 105, each plus `runPlaytest {mode = "full"}` after its merge; CM2-BREAKART2 L3 step 45 and CM2-FIRSMALL-B step 64 with CM2-V2-SPT after their uploads (PC-41, PC-42). Full wording (plans, headless counts, schemas): archive SLIM21.

- **CM2-DECORECON-b** (post-ad, `wip/CM2-DECORECON-b`, plan `docs/plans/CM2-DECORECON-b.md` with Amendment 1; headless 1576/1576): Studio deferred: step 51c PREMIUM_DECOR (receipt grants once, replay no second item, place, +16 %, `Shop.Prompt` ComingSoon with no prompt shown, rejoin keeps it) plus steps 51, 91, 100 and the visual check of the Robux cells (after PC-50 uploads the models; before that no cell exists); run at the merge (Launch order item 3, step 1b).
- **CM2-FAVPROMPT and CM2-INVITE** (no plan, client UI only; Studio 2026-12-03 steps 1-7 all BLOCKED: the test save is past goal 2, the Team panel is not reachable by hook, 780x281 needs window emulation) go to the CM2-RC10 live and phone checks (8) with a fresh account. Open: FAVPROMPT (1) one favorite prompt about 3 s after goal 2, none after goal 3, and during the tutorial it waits and fires once about 3 s after the tutorial ends; INVITE (4) "Invite friends" at the top row of the Team footer, (5) visible only when `SocialService:CanSendGameInviteAsync` is true, (6) tap opens the dialog, no error spam, (7) layout on desktop and 780x281 (member list >= 56 px, buttons >= 44 px, no overlap). Full wording: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`.
- **CM2-VIP residual** (plan `docs/plans/CM2-VIP.md`). Open, in the CM2-RC10 live check (8): (1) `VipGuest = 3739643915` is on `main` (CM2-VIPID, PC-39 done); the owner pays 5 Robux once live: VIP drives up in the sports car, prompt, receipt grants, buys one tree at 10x, a repeated receipt grants nothing; (2) by eye: avatar, car and badge at the entrance. Fallback `GameConfig.VipGuest.Enabled = false`.
- **CM2-BUS residual** (plan `docs/plans/CM2-BUS.md` with Amendment 1). Open: (2) phone frame time with the bus in view and traffic on (CPU and GPU <= 33 ms, no stutter) in the CM2-RC10 live check (8); FAIL: hotfix `Traffic.Bus.Enabled = false`; (3) screenshots BLOCKED (`screen_capture` renders the 3D world black), look check by the owner.
- **CM2-TRAFFIC** (781fdde). Open: phone frame time (CPU and GPU <= 33 ms, camera down the road at the bridge 30 s, >= 3 cars) in the CM2-RC10 live check (8); FAIL: hotfix `Enabled = false`; screenshots BLOCKED, owner look check. Note: the smoke run took 384 s with step 101 (the 180 s cap covers the 13 smoke steps only).
- **Watch: step 37 NPC_WALK snap (flaky)**: full run 2026-12-04 and the CM2-50 full run (110/111 at 89a8a04) each snapped once in WalkingToCar@(~15,32.7)->(17.0,33.0), 0/3 solo reruns. Owner ruling: no fix before the freeze, CM2-NPCSNAP stays `later`, CM2-RC10 repeats the full run.
- **CM2-NETSELF residual** (plan `docs/plans/CM2-NETSELF.md` with Amendment A1; the real-input hold BLOCKED by the tool). Open, in the CM2-RC10 live check (8): the owner nets a tree by a real hold (E) on the manual machine and on the electric machine (late save with a Netter): one "Net tree!" prompt (no "Drop tree" on the electric machine), the slide animation, the tree is netted in the hand. FAIL: hotfix `Netting.SelfNetElectric = false` (the registry fix stays).
- **CM2-EVENTART residual** (plan `docs/plans/CM2-EVENTART.md`). Open, in the CM2-RC10 live checks (8): (a) the natural `vipArrived` toast (the Studio run injected it via `Remotes.Notify`, so client rendering was seen, not the trigger) shows the VIP hat badge, the next other toast brings the sage badge back; the cane is not distinguishable at toast size, look by eye; (b) phone 844x390: event window header picture and pack row picture (52x52, text at x=60) without overlap, community pop-up picture left of the body with `TextFits` true, VIP toast badge; (c) with art absent today's look stays (proven headless and by `probe ""` 0). FAIL: the art falls back by itself, no switch needed. The garland over the community pop-up title (COMMBOOST (d)) existed before and is not caused by EVENTART.
- **CM2-VIPLOOK residual** (plan `docs/plans/CM2-VIPLOOK.md`; front screenshot BLOCKED): in the CM2-RC10 live check (8) by eye: the VIP reads as rich (top hat, gold band, sunglasses, fur collar, long coat).
- **CM2-COMMBOOST residual** (plan `docs/plans/CM2-COMMBOOST.md`; BLOCKED: real rejoin, "Tutorial" state, 844x390): in the CM2-RC10 live and phone checks (8): (a) a real rejoin after a claim shows no pop-up; (b) with the tutorial active the pop-up stays hidden; (c) phone 844x390: no overlap, `TextFits` true; (d) the title is partly covered by the garland strip: offset it below the garland in `UiTheme.communityPopupLayout` or fix by eye; (e) a real group member claims live (GetGroupsAsync).
- **CM2-ADVNEW residual** (plan `docs/plans/CM2-ADVNEW.md`): in the CM2-RC10 live checks (8) by eye: an account that began on Dec 6 or later shows the earlier doors as plain closed doors (no grey tint, no "Missed"), Missed only from the first day on.
- **CM2-DECOPICS and CM2-OWNEDART residual**: in the CM2-RC10 live checks (8): (a) decor crate cells show the owner pictures and 0 `Viewport` on a save that owns decor; (b) an owned game pass shows `art_btn_owned`, "Owned", check badge, no ribbon (the hook `shopPasses` did not flip the card; likely a hook limitation); (c) phone 844x390: owned word fits, badge 20 px clear of the name, Cocoa "Yours!" green. Known console noise: 6x `rbxassetid://203785492 ... Asset type does not match`. A FAIL becomes a fix task.
- **CM2-SUPPROWS**: phone 844x390 (emulator, else CM2-RC10 phone check (8)): `Picture` 42, text 15, `TextFits` true, buttons >= 44 px, all text >= 12 px.
- **CM2-ADVRULES, CM2-ADVREVEAL, CM2-WBCARD, CM2-HUDTILE10 residual**: in the CM2-RC10 live checks (8) by hand: (a) the grey tint of a Missed door reads clearly grey, no Limited tag on Market items; (b) ADVREVEAL phone 666x374: centre card inside the safe area, count-up and Limited pill readable, a tap closes it; (c) WBCARD phone: two-line card unclipped, height <= 200 px, button reachable; (d) HUDTILE10 phone: left tile column larger and clear of the top bar, pills and the Layout/Decorate tiles. Studio-only test save "Reveal Test" (id `4584569287_ae357a0eaa13adca`) remains; delete by hand when convenient.
- **CM2-41CASH NOTE path** (plan `docs/plans/CM2-41CASH.md`): the `NOTE 41 cash outside the checkouts` line was never printed (no claimable reward in R2); see it in any later run where a quest is claimed; no dedicated run.
- **CM2-G9d-c and CM2-SPAWNPOP residual** (BLOCKED in Studio: tutorial hint on a new save): in the CM2-RC10 live checks (8): a new account shows the tutorial hint bar within 2 s of spawn and no delayed window covers it for 20 s. Known noise: `[ART] MissingArtAsset Trees/FrostcrownFir/Small`.
- **CM2-GOALPOP** (plan `docs/plans/CM2-GOALPOP.md` + Amendments): open plan Playtest steps 3-5 on desktop 1564x730 (3 rejoin: during the welcome toast `blockers.toast` true and `visible` false, afterwards `goalcard` `pop.key` `ladder:<step>` or `quest:<period>:<slot>`, `pop.remaining` > 0; 4 step 90 hold: `goalcard settle` keeps the ONB4 values; 5 fresh save: hint bar and arrow, card hidden, after the tutorial the card pops once and `questbadge` `shown` true; Quests opened/closed 20 times keeps one `AlertBadge`, badge inside the tile) and the phone 666x374 badge (>= 24 px at the tile corner, `probe ""` 0) in the RC10 phone check (8). Full wording: archive SLIM18.
- **CM2-35b** (plan `docs/plans/CM2-35b.md`): open: step 2 (sell one tree, `analyticsdiff week` diffs 0 and soldToday +1; sale helpers are runner-internal, BLOCKED), the Analytics screenshot, phone 666x374 (range buttons >= 44, bars and rows inside the page) in the RC10 phone check (8).
- **CM2-LAYOUTCAM residual** (BLOCKED in Studio: real mouse click, phone): in the CM2-RC10 live checks (8): overhead camera shows the whole lot, a real click selects decor, Place!/Cancel work, camera returns on exit; phone 666x374: tap selects, drag moves the ghost, all four lot corners in view.
- **CM2-LAYOUTFIX residual**: in the CM2-RC10 live checks (8): phone 666x374 tap on the Layout tile, tap a decoration then drag, four lot corners in view; real click and drag on the Cocoa Machine, and a real click on a display tree or the netting machine selects nothing (plan Playtest steps 4-5, dropped by Amendment 3, code unchanged); after Done or a death the camera is the normal one (a Studio MCP tool artifact once left Scriptable, see plan Amendment 3).
- **CM2-ANALYTICSBARS residual**: in the CM2-RC10 live checks (8) by hand: the 7-day zero-day stub with "0" (the test save had no zero day; the headless test covers it) and the phone 844x390 view.
- **CM2-NETANIM residual** (BLOCKED in Studio: M1/M2, phone frame time): in the CM2-RC10 live checks (8) by hand: M1 hold E 2 s at "Net tree!": a copy slides Mouth to Exit, bare before the net ring and netted after, carried tree hidden then back netted; M2 release E after about 1 s: copy vanishes, carried tree back bare; phone 666x374: electric and manual slides run without frame drops.
- **CM2-PRICES and CM2-DECORECON-a residual**: in the CM2-RC10 live checks (8): (a) after the Hub price change at the publish, the shop cards show 49 (Starter), 19, 79, 199, 499, 699 and 9 Robux (they show the live Marketplace price until then); (b) the decor shop cells and the phone (120 px cells) show the gold "+X% customers" badge without overlapping the Limited pill. A FAIL becomes a fix task.
- **CM2-SHOPSCROLL** (plan `docs/plans/CM2-SHOPSCROLL.md` + Amendments 1 and 2): plan step 6 phone 666x374 (buttons >= 44, one card row visible, touch-drag top to Coming soon, open/close 20 times keeps `Product_*`, `Header_*`, `Grid_*` counts stable), step 7 "Loading..." and Buy error status above `Header_Starter` with F9 clean, screenshots, SHOPART6 (d) pictures (Studio UiSkins 150/150 TimedOut is known; RC10 live check (6)). Full wording: archive SLIM18.
- **CM2-32/33a RC10 live**: by hand: Move ghost colours (green/red) and Place!; Move for the Cocoa Machine; a display tree and the netting machine are not selectable; L in stocking toggles the row and never opens layout mode (the layout L key is removed by CM2-LAYOUTFIX).
- **CM2-G9d-a residual**: RC10 live: Land tab HQ 2 line "4 new tree species" without "(coming soon)", placement title "Placing White Pine" fits.
- **CM2-35c** (plan `docs/plans/CM2-35c.md`): open: the Decorations block screenshot of the Analytics tab, in the CM2-RC10 checks. Fallback: `DecorAppeal.SightseersEnabled = false`.
- **CM2-TOASTFIT** (Studio all BLOCKED, no toast trigger in Studio; stays queued): desktop 1564x730: (1) welcome, storm ("Snowstorm in 4s!") and error toasts as tall as their text (one line ~34 px, two ~52 px, >= 32 px), centred, slide plays, `probe ""` 0; (2) a two-line toast reaches 8 px below the 44 px toast row: only touches the hint bar or offer popup, no overlap; (3) skinned toast resizes with the toast; phone 666x374 in the RC10 phone check (8).
- **CM2-SHOPART6** (Studio NOT run): run with CM2-SHOPSCROLL: every shop card and the Starter banner show their picture, the five cash packs visibly grow, F9 has no `[UiSkins] ... failed`, no cream-card halo at 2x.
- **CM2-PCSETICONS** (Studio NOT run): desktop 1564x730: lot computer Settings menu shows five pictures (Saves, My team, Back, Find players, Sound), `probe ""` 0, Find players and Sound show the real gingerbread magnifier and gramophone after `generate`; phone in the RC10 phone check (8).
- **CM2-HQFX** (plan `docs/plans/CM2-HQFX.md`): open: FPS on vs off over 10 s (limit drop <= 5 %; BLOCKED) and screenshots; the on-device look goes into the RC10 live/phone check (smoke above the chimneys of HQ 3 and 4, warm window glow, no stutter).
- **CM2-LMTABS** (plan `docs/plans/CM2-LMTABS.md`): open: screenshots, 1920x1022 and phone 844x390 and 667x317 (tab column scrolls, Analytics visible when selected) in the RC10 phone check (8).
- **CM2-RADIO1** (plan `docs/plans/CM2-RADIO1.md` + Amendment 1): "RC10 live" items: (1) by ear on a real device: each radio track 1-4 and the rotation audible at the music volume; (2) two clients: a visitor sees no radio prompt on a foreign plot and the owner's pick leaves the visitor's `musicstate` unchanged; (3) picker screenshots desktop and phone 844x390 and 667x317 (five buttons >= 44 px, `probe` 0). The owner's Studio save sits at radio Off (`MusicTrack` 0).
- **Older ticked tasks, open readings only** (screenshots BLOCKED because `screen_capture` renders the 3D world black; "RC10 phone" = phone check (8); full text of each: archive SLIM18):
  - **CM2-PEDS**: client counts at quality 2 (3) and 10 (6) BLOCKED (`SavedQualityLevel` not settable); road screenshot; phone frame time.
  - **CM2-DECO2d**: Studio look of `Decor/CocoaMachine` (lit `Glow` panel, cup nook, mat outside the collider) and `Props/CocoaCup` in COCOA1 step 96 (g); desktop screenshot.
  - **CM2-45c**: two panel screenshots via `eventNow` (2026-12-16 12:00 UTC "Winter Fair", "Ends in 3d 12h", "Fair Pack" $5,000; 2026-12-23 12:00 UTC "Christmas Eve Market", "Christmas Eve Pack" $8,500); clear the override after.
  - **CM2-NET4**, **CM2-NET3**: client look (machine travel, motor shake, prompts, "+$17 net bonus" toast, Land card "Netting Machine"; four worker cards incl. Netter) and phone 844x390 probe 0 (RC10 phone); Netter stands on the ground patch (see CM2-BREAKART2).
  - **CM2-DECO3**, **CM2-DECO1**: crate UI by mouse (Decorate tile, B, ghost green to red, Turn, Place!, Pick up, probe 0 at 1920x1080; MCP mouse unreliable), panel screenshots; phone probe.
  - **CM2-ONB7**, **CM2-ONB4**, **CM2-NET1**, **CM2-45b**, **CM2-BREAKART**: screenshots (square board and shadow lot sign; ONB4 card; manual machine and netted carried tree; Frost Market panel at 2026-12-06 12:00 UTC "Frost Pack" $2,000; break area); phone probes 0 (RC10 phone).
  - **CM2-ONB5**: plan Playtest steps 1-5 on desktop 1564x730 (`FirstSaleAt` then `returnhooks state`; `returnhooks welcome` probe 0 and `press Go`; `press SavesButton` Session card; rejoin welcome) and phone 844x390 probe.
  - **CM2-PLACEICONS**, **CM2-ADVTILE**, **CM2-ADVART**: the plans' Playtest steps (desktop 1564x730 art readings, `probe ""` 0, screenshots) and phones.
  - **CM2-NOLAYOUT**: (3) at the bay the Stock prompt opens `StockingUI`, hint `Place the tree`; (4) key L away from the bay opens `StockingUI` on the lowest bay with trees (also closes CM2-UIREF-HUD (3)); (5) phones.
  - **Phone readings 844x390 and 667x317 (RC10 phone check (8))**: **CM2-UIHALF** (column 92x122, `Hud` 128x95), **CM2-LMSTYLE-0, -a, -b, -c**, **CM2-PCMENU** P2, **CM2-LMFIX** L2, **CM2-UICENTER** U2, **CM2-PLACEBAR** steps 1-3.
  - **CM2-UIFIX1**: with every window closed `Hud.AbsolutePosition.Y + 58` is 20 +-4; on-screen gaps of `QuestPanel` (522,58,520,577, gaps 36/37) and `AdventPanel` (502,67,560,560, gaps 45/45), `probe ""` 0.
  - **CM2-STORM**: step 6 visual readings (1565x730, 1024x710, two clients), phones. **CM2-STORMWIND**: (b) `GetProductInfo` AssetTypeId 3 and `PreloadAsync` TimeLength 5-240 s for 97357579003831, else alternates 88733565266906, 116565742544806, else `WindSoundId = nil`; (c) `stormNow {mode="warning"}` then `IsPlaying`/`Looped` true after 6 s, `{mode="end"}` false within 6 s, then `{mode="auto"}`.
  - **CM2-ONB6**: plan Playtest step 3 on a phone (`welcomeGiftFirstJoin {at=1796587200}`, `welcomeGiftClear`, rejoin). **CM2-ONB3B**: Stock trail on the arriving bay (needs a hook), `SoundService.Effects.Cash` and first-sale sound, desktop screenshots, phone.
  - **CM2-SPAWNb**: J7 phone 666x374; `JoinSaveId`, `PlotPickSaveId`, teleport, two clients, "server full" via JoinFlow_Test + CM2-RC8. **CM2-KID3**: T4 phone; no hook reaches quest panel, event shop and shop error lines, stocking reason line, T2 no-trees half (needs `ui.forceStatus`, `stocking.forceReason`). **CM2-KID3b**: "Claim day N", phone. **CM2-KID3c**: team rows with a co-op save, `saveError*` lines, phone.
  - **CM2-PLAQUE**: `probe` with the plaque on finder, Music, Team, save picker, code pad, Stocking bar header, Break area header; 1920x1080, 1024x710, phone 666x374. **CM2-UIREF-LM, LMb, LMc**: phone readings, desktop `RecentOrder1` layout and states `noFreeBay`, `notEnoughBays`, `supplierOutOfStock`, `recommendNothing`, `recentOrderPreparing`. **CM2-UIREF-HUD**: (1) desktop geometry, (2) phone. **CM2-SAVESTAT**: save panel screenshots, `probe ""` 0, profile v2 from the DataStore.
  - **CM2-UIREF-ICONS, ICONSb, ICONS2, ICONS3**: per-plan art readings, screenshots, `probe ""` 0. **CM2-HQART1..4**: per tier road screenshot; steps 21, 58, 59, 66; **CM2-13D**: `Computer` <= 1.5 studs above the desk. **CM2-OFFERPOP**: O6 phone 666x374 (`probe "OfferUI"` 0, Close 44x44), O5 purchase dialog.
  - **CM2-VIBE1**: in a `rojo build` place: client Lighting at ClockTime 14 and 22, `NightLight`, snow rate 60, step 61, `Technology` Future; quality 1-3. **CM2-RC4 residual**: snow quality 1-3, ORD save switch. **CM2-UICLIP**: `probe` 0 on PlotPicker. **CM2-VIBE5 B1-B3**: road screenshot of green firs.
  - **CM2-TUTHOOK**: on a fresh save, `resetTutorial`, Supplier page, `AddRecommended` fills the cart, then the tutorial target moves to `OrderTrees`. **CM2-14W**: on all 6 plots truck cab toward the road and car nose into the lot (desktop).
  - **CM2-43** (22): Roblox language Deutsch: UI reads English, supplier rows "HIGH DEMAND"/"LOW DEMAND", cart over the preview limit "Your order: ..., + N more" -> CM2-RC10 live check (8) on the owner's phone; its PASS ticks 22. **CM2-UI1**: tablet -> UIP. **CM2-RAILSKIN**: Advent/Event rail label fit, 1024x710 `probe "HudRailUI"` 0 -> UIP tablet. **CM2-UIPOLISH**: with `DailyClaimable` or an advent card due, open and close a window: `MiniDaily`/`MiniAdvent` stay, no nil-call; Closed/Paused pill; 1024x710 `probe ""` 0 -> UIP tablet ("MemoryStoreService InternalError ... _Studio" is noise).
- **CM2-G18** (plan `docs/plans/CM2-G18.md`, code committed, NOT ticked; `SoundIds` shipped by CM2-G18S): open: step 5 (real rejoin through the DataStore, BLOCKED) and 6c (owner presses a button and hears the click; drops a carried tree onto the wrong car and hears the Error toast, Amendment 1) in the CM2-RC10 live check (8). G18 ticks when steps 5 and 6c have passed; then remove this entry.

## How to work
- Pick the next task from `docs/BACKLOG_INDEX.md` (column `#` = pick order) and read only its entry here (grep by ID). Work in dependency order ("Rules for the order"); a task ends with implementation, tests, a PROGRESS entry, the commit SHA and reviewer evidence, never on code generation alone.
- **Index rule (CM2-BLIDX):** every agent that ticks a task, files one, or changes its status, depends or PC entry updates the task's row in `docs/BACKLOG_INDEX.md` in the same commit (a ticked task's row is removed, the rows after it are renumbered); a change to "Studio-Test ausstehend" also updates the index queue line. The reviewer checks it before committing. Each open task has exactly one open-checkbox entry here and one index row.
- CM2-01..CM2-50 are **planning IDs**; `(#n)` is the GitHub issue `https://github.com/Valentindghjg/Christmas-market2/issues/n` (CM2-01..19 → #1–#19, CM2-20..50 → #21–#51; the P0–P5 mapping: `docs/archive/BACKLOG_DONE_2026-11-29.md`). The owner closes an issue when the line that covers it is done. Publication and paid actions require explicit owner approval.
- Old follow-up IDs (2026-11-21 review) still open: R4 → line 32, G18 → line 21; the full mapping: archive SLIM21.
- **Repo hygiene:** `.claude/settings.local.json` exists, is not git-ignored and must never be committed; stage files by name, never `git add -A` or `git add .`.

## Recurring task: CM2-SLIM repo hygiene (owner decision 2026-11-24)
One `cm2-task` per run, ID `CM2-SLIM` plus its date. **Tier S**: no planner; `implementer` (Sonnet medium) works from the plan below; `reviewer` puts `(CM2-SLIM)` in every commit subject (the due check finds the last run by it).

**Due** (hasseln step 2 checks it before picking a task; by hand: `cm2-task CM2-SLIM`) when any holds: no commit subject has `CM2-SLIM` yet; 8 or more `feat`/`fix` commits since the last one (`git log --oneline <last SLIM sha>..HEAD | grep -cE "^[0-9a-f]+ (feat|fix)"`); `docs/CLAUDE_BACKLOG.md` or `docs/DECISION_LOG.md` over 80 KB, or `CLAUDE.md` over 16 KB; the next task is CM2-47 (QA) or CM2-48 (release candidate); or the open tasks and the index rows differ in number (`grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md` vs `grep -cE '^\| [0-9]+ \|' docs/BACKLOG_INDEX.md`; that run rebuilds the index rows from the backlog entries).

**Plan:** Goal, Method, Find, Fix, File-do-not-fix and Accept stand unchanged in the standing plan `docs/plans/CM2-SLIM.md` (tier S; moved by CM2-SLIM4b); each run passes that path to `implementer`. Open entries of tasks filed to start after CM2-RC9 (now CM2-RC10) live in `docs/BACKLOG_LATER.md` (run 13; stubs stay here); the method for it: the plan's Amendment 1.

Runs: 1-20 from 2026-11-25 to 2026-12-05 (`git log --grep CM2-SLIM`; run list with archives verbatim in archive SLIM21; latest archives `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05.md`, `docs/archive/DECISION_LOG_2026-12-03.md`). 2026-12-05 run 21: backlog under 80 KB (archives `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`, `docs/archive/BACKLOG_OPEN_2026-12-05_SLIM21.md`). Planner ruling (run 21): no 2026-12-03 owner entry of `docs/DECISION_LOG.md` is wholly superseded, so none moved and the log stays over 80 KB; the next run needs a rule change (e.g. owner entries of done tasks move as binding archive, as runs 13-18 did) by the owner or `planner-high`. Follow-ups CM2-SLIM1..10 and SLIM4b are done (archives); the splits 25a–25c come after launch.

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
Binding (a PC entry's "Danach" pointing here means this list). hasseln step 1 checks each PC `Prüfen` field; a task whose PC entry is open is skipped for that run. If Rojo drops again, the planner reopens PC-11 and Studio criteria go to "Studio-Test ausstehend" (code work goes on). Done: 0, 0a–0d, 23–25, CM2-CLEAN1, CLEAN2, BLIDX (details: archive SLIM21).
0e-0i. **Done items 0e (cleanup, onboarding), 0f (kid-simple UI), 0g (netting machine), 0h (decorations, hot chocolate machine), 0i (HQ art upgrade)**: all on `main` and shipping in CM2-RC10; their orders and rules verbatim: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md` (section "Launch items 0e-0i"). Kid-simple UI rules 1-7: PRODUCT_SPEC top bullet "Kid-simple UI".
1. **Pick order to the freeze** (planner refresh 2026-12-04, done steps trimmed by CM2-SLIM run 21; owner 2026-12-02 "one release before the ad"): open, in order: **CM2-DECORPLACE** (L) → **CM2-LAYOUT5** (L) → **CM2-PLACEGHOST** (M) (all three item 2a) → CM2-DECORBADGE-ART after PC-46 → **CM2-49T** (PC-12 after TUT5; a time > 3:00 files an M fix task right after line 14) → **22a4 CM2-UIP** (PC-14, owner at the PC; ticks 22a and CM2-VIBE4 with the RC10 phone check) → **CM2-ARTREF** (PC-1; a deviation becomes a MODEL rework with an owner upload after the freeze) → readings rows (G18, 49, 43, UI3, UI, VIBE4: ticked by their readings, no pick) → **CM2-50** (status 110/111 at 89a8a04, only the step 37 flake) → **CM2-RC10** at the freeze (Sun 2026-12-06 about 12:00 CET; it repeats the full run on the cut SHA). Any M fix task filed for a FAIL goes right after the failing line. The friends test (line 15) stays optional. After the publish (from ~17:00 CET): PC-41 → CM2-BREAKART2 L1 and PC-42 → CM2-FIRSMALL-B L1, each on its wip branch, nothing merged. Done from this order: EVENTART, VIPID, PRICES, DECORECON-a, DECORBADGE, PLACEBAR-CLOSE, STORMPLUS, TUT5, CHECKOUTCARRY (residuals in "Studio-Test ausstehend"). Full wording: archive SLIM21 (older: SLIM19).
1a-1f. **Owner-feedback batches of 2026-12-03** (RC10 owner feedback, Advent and welcome-card wishes, "Owned" picture and supplier rows, favorite/invite/Advent for new players/community boost, customer cars, bus and VIP guest): all done except CM2-49T; Studio residuals in "Studio-Test ausstehend" (with each switch-off hotfix). Lane notes, freeze-risk rules and orders verbatim: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md` (section "Launch order items 1a-1f"); this line before the trim: archive SLIM21.
2. Then **Gate C** (N6): owner 2026-12-02: the whole December scope (Gate C through CM2-50; rows `later` and `owner` excluded) is the target for CM2-RC10 on Sun 2026-12-06; what misses the freeze ships after the ad. Done history (G18S, the RC8 hold, CM2-45c): archive SLIM21.
2a. **Owner feedback 2026-12-05 ~01:35, ~01:45 and ~01:55 (before the freeze)** (planner 2026-12-05; DECISION_LOG 2026-12-05; order base chat ~02:15): open: **CM2-DECORPLACE** (L, decor placement like tree placement) → **CM2-LAYOUT5** (L, layout mode a five-year-old can use) → **CM2-PLACEGHOST** (M, shares `src/client/PlaceGhost.lua` with DECORPLACE, depends on it); CM2-DECORBADGE-ART follows PC-46 (optional owner picture). Each goes into RC10 only if done and green by Sun 2026-12-06 12:00 CET, else after the ad from `wip/<ID>`. **Done 2026-12-05:** CM2-DECORBADGE (73fb418), CM2-PLACEBAR-CLOSE (7e40d70), CM2-STORMPLUS (3156377), CM2-TUT5 (merge c124120; supersedes the content of line 14 CM2-49, 49T times the new tutorial), CM2-CHECKOUTCARRY (merge 34cc030); their residual checks sit in "Studio-Test ausstehend". Full wording: archive SLIM21.
2b. **RC10 wip exception** (planner 2026-12-04, PC-45): done 2026-12-05: CM2-VIPID, CM2-DECORECON-a and CM2-PRICES are merged to `main` (6ec2cce, 87e94fd, 9be89a7) with their Studio steps passed and are in the RC10 cut. Full wording: archive SLIM21.
3. **Post-ad merge order** (planner 2026-12-04; owner rule: no wip merge into `main` before RC10; starts Thu 2026-12-10 09:00 CET, when the ad ends; each merge needs its Studio test before it is pushed to `main`; hotfixes during the ad go first): (1) **CM2-GAMEPAD** (`wip/CM2-GAMEPAD` @ 69722e3; Studio GP1-GP4) → (1b) **CM2-DECORECON-m and -b** (owner 2026-12-04 ~18:30, confirmed „sind ok“: first post-ad update, before SEASON2; `wip/CM2-DECORECON-b`, stacked on `wip/CM2-DECORECON-a` if -a missed RC10, merged together; no schema bump; Studio step 51c plus 51, 91, 100; CM2-DECORECON-ID follows after PC-44 as its own S update) → (2) **CM2-G9d-b** (`wip/CM2-G9d-b` @ 0ed3fe0, schema 31; Studio step 104, then a full run) → (3) **CM2-32/33b** (`wip/CM2-32-33b` @ f2c10e4, stacked on G9d-b, schema 32; Studio step 105, then a full run) → (4) **CM2-SEASON2** (`wip/CM2-SEASON2`; owner 2026-12-04 ~17:10, top post-ad priority: SEASON2-D design docs on `main` from the RC10 publish, a-c code on the branch from `main`, files disjoint from the chain above where possible, schema 33 only if SEASON2-D needs it; Studio per its plans plus a full run; target published by Sun 2026-12-20, flips by itself 2026-12-26 00:00 UTC) → (5) **CM2-FIRSMALL-B** together with **CM2-V2-SPT** (`wip/CM2-FIRSMALL-B` @ 1cf3b83 after PC-42; step 64 PASS) → (6) **CM2-BREAKART2** (`wip/CM2-BREAKART2` after PC-41; L2 docs, L3 step 45; art only, may go earlier with any merge once its Studio step passes) → (7) **CM2-REBIRTH** (`wip/CM2-REBIRTH` from `main`, schema 34, or 33 if SEASON2 takes none; Studio per its plan plus a full run). Then the `later` rows in index order (CM2-DELIVERY and CM2-VISIT first, owner order); CM2-G17a-d only when the owner schedules the season pass. Workflow rows (planner 2026-12-05, base-chat research `docs/research/2026-12-05_WORKFLOW_RESEARCH.md`, owner ~02:15 "results go to hasseln"): CM2-WF-ART3D feeds the SEASON2 design before CM2-SEASON2-b; CM2-WF-HEADLESS and CM2-WF-UIART follow REBIRTH in the index order; WF-HEADLESS step 1 and WF-ART3D may run earlier as fallback work (Studio down or a task waiting), never ahead of a pre-freeze row. W4 (usage and config: hooks, cache TTL, CLAUDE.md slimming, Haiku for mechanical steps) is the base chat's own after the RC10 publish, not a row; no agent touches `.claude/` for it.
- **RC10 cut:** code freeze Sun 2026-12-06 about 12:00 CET; ONB6WIN must be in it; everything else done and green by then goes in, the rest ships after the ad (from Thu 2026-12-10 09:00 CET); no Part placeholder live (NET1 only with the NET2 art, a decoration only with its model). The applied CM2-50a cut line and the dropped RC8/RC9: archive SLIM21.

**Ticked tasks:** the grouped `[x]` lists of CM2-SLIM run 19 (launch items 0d-0i, Gates B and C, items 1a-1f) are verbatim in `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`, the single pointer lines in `docs/archive/BACKLOG_DONE_2026-12-04_SLIM19.md`. A newly ticked task adds its own `[x]` line under its section as before.

- [ ] **CM2-KID2b Server gate: supplier actions only at the lot computer** · L · Depends: KID2. Full entry: `docs/BACKLOG_LATER.md`.

- [ ] **CM2-RC10 Release before the ad** (owner 2026-12-02, DECISION_LOG "one release before the ad"; replaces CM2-RC9 and the RC8 publish; old RC9 text: `docs/archive/BACKLOG_DONE_2026-12-02_RC10PLAN.md`) · S (Studio runs and docs only) · Depends: CM2-ONB6WIN; time: starts at the code freeze Sun 2026-12-06 about 12:00 CET (hasseln stops picking then); whatever else is done and green on `main` goes in. Accept:
    - (a) On the cut SHA: standard checks, `lune run tools/check.luau`, `runPlaytest` full and soak PASS, `art.luau verify` 0 pending 0 failed, `git status --short src tests assets/art default.project.json` empty. A FAIL is fixed by about 16:00 CET or the failing task's commits are reverted by a new commit (never ONB6WIN, never a force-push), then the runs repeat.
    - (a1) PC-20 check (Studio, before B6b): after reopening the place, `ReplicatedStorage.ArtAssets` holds none of the CC0 templates named in `docs/plans/CM2-44.md` P1 (all Models ArtSource "blender"); if one is found, delete it and save the place (Ctrl+S, no publish).
    - (b) No Part placeholder live: NET1 only with the NET2 art; no decoration sold or placeable without its landed model.
    - (c) The planner files "PC-31 RC10 veröffentlichen" with the SHA and the steps of the dropped PC-30 (Studio restart, `git status` and docs-only diff check, B6b steps 1-4, Publish with "Restart servers for updates", version number; then, only if CM2-PRICES is in the cut, right after the publish: the owner sets the 7 Creator Hub prices (Monetization → Developer Products → product → price → Save): Cash Rush 9, Mountain Treasury 699, Village Vault 499, Cabin Chest 199, Sleigh Sack 79, Pinecone Purse 19, Tree Lot Starter Kit 49; Hot Cider Round stays 5; never before the publish, the live RC7 would show wrong prices; live check: shop cards and the purchase prompt of the Pinecone Purse both say 19), publish by about 17:00 CET, and the live checks: (1) "Being played by X – Join" teleports into that server (also from the "Join friend" pad; a slow teleport grants no own plot; "server full" shows an error); (2) two real clients: player 1 Saves → Duo → code, player 2 "Join friend" → keypad → lands on player 1's plot; (3) an account without a save plays after at most 2 taps; (6) icons and skins load (F9: no `[UiSkins] … failed`, or "all N skin pieces loaded" after "retrying in the background"); (6b) UI skins load (no flat look) on PC and phone in the live game; if they stay flat live: check F9 for `[UiSkins]`, wait for the background retry, rejoin, and re-run `lune run tools/ui/ui_assets.luau status`; still flat after that is a no-go item for the owner to decide (`ui_assets status` on 2026-12-04: 183 ok, 0 pending, 0 unresolved, 183 recorded, so the uploads are fine and the Studio timeouts are Studio-only; Studio logged `[UiSkins] 150 of 150 skin pieces failed after 3 attempts, flat look, retrying in the background: art_advent_backdrop=TimedOut, …` after step 19 on 2026-12-03; known in Studio since 2026-12-02); (8) the owner's real-phone check of the UI added after RC7 (about 10 min, phone in landscape; replaces the PC-14 emulator readings, owner 2026-12-03): HUD column and top bar (UIHALF, UICENTER, UIREF-HUD); PC menu tile and tutorial arrow (PCMENU); Lot Manager tabs, stacked details, recent order (LMSTYLE, LMFIX, UIREF-LM, LMb, LMc); placing bar at a bay with icons, plaque, garland and the Stock prompt (PLACEBAR, PLACEICONS, NOLAYOUT); Advent calendar tiles and art (ADVTILE, ADVART); plaques and the save panel (PLAQUE, SAVESTAT); plot pick on join (SPAWNb J7); status lines and the offer popup (KID3, KID3b, KID3c, OFFERPOP); Welcome back card (WBCARD), Advent centre reveal (ADVREVEAL), left HUD tile column (HUDTILE10); welcome gift toast, first-goals card, return welcome, square board and lot sign, ground trail (ONB6, ONB4, ONB5, ONB7, ONB3B); Decor panel, crate placement, cocoa machine (DECO1, DECO3, COCOA1); netting prompts, Netter card, Land card (NET1, NET3, NET4); break area, snowstorm, passers-by frame rate (BREAKART, STORM, PEDS); after the Hub price change the shop cards show 49/19/79/199/499/699/9 Robux (CM2-PRICES); the decor shop cells and the phone cells show the "+X% customers" badge without overlapping the Limited pill (CM2-DECORECON-a); then with Roblox language Deutsch: the UI stays English, supplier rows "HIGH DEMAND"/"LOW DEMAND", a long cart "+ N more" (CM2-43). overhead layout camera: real mouse click selects a decor, phone tap and drag, four lot corners in view (CM2-LAYOUTCAM step 5 and phone, BLOCKED in Studio 2026-12-03); The owner answers "RC10 Handy passt" or names what does not fit; on PASS the reviewer removes the "RC10 phone" parts from "Studio-Test ausstehend" and ticks 22 and 22a3; a FAIL becomes a hotfix task; new account: tutorial hint bar within 2 s of spawn and not covered by a delayed window for 20 s (CM2-SPAWNPOP step 5, BLOCKED in Studio 2026-12-03); (9) VIP purchase (only if CM2-VIPID is in the cut, else the VIP ships hidden): the owner pays 5 Robux once on the live game, the VIP drives up in the sports car, the prompt shows, the receipt grants, he buys one tree at 10x, a second receipt for the same purchase grants nothing; plus B6b step 6; optional (7): after 21:00 CET a new account gets the welcome gift once.
    - (d) RELEASE_CHECKLIST (the RC8 line replaced), the backlog header and "Für dich am PC" name the SHA; PROGRESS lists the tasks in it and those that ship after the ad.
    - (e) During the ad (to Thu 2026-12-10 08:59 CET) only hotfixes go live, no server restart without need.

- [ ] **CM2-BREAKART2 Fourth break-area seat** · MODEL · Depends: PC-41 (after the RC10 publish). Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-FIRSMALL-B Small and Medium models for the two special trees** · MODEL · Depends: CM2-FIRSMALL, V2-SPT (L2 only), PC-42. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-KITBALL `K.ball` docs match the kit** (planner 2026-12-05, CM2-DECORECON-m Amendment 2: `detail` 0 and 1 both give 20 triangles, the docs say 80) · S · Depends: CM2-DECORECON-m merged (post-ad). Change only text, never behaviour: the `ball` docstring in `tools/art/kit/cm2_kit.py` and the `K.ball` row in `.claude/skills/cm2-modeling/SKILL.md` say "detail 0 and 1 = 20 triangles, 2 = 80, 3 = 320". Accept: rebuilding DecorToyTrain and DecorWorkshopElf prints the committed `CM2_KIT_OK triangles=` values; `lune run tools/check.luau` PASS.

**Launch item 0d: vibe pass** (owner 2026-11-28 evening): done (VIBE1, VIBE2, VIBE2B–2D, VIBE3, VIBE3W, VIBE5, RAILSKIN, UISKIN, RC5FIX, HANG41, UIPOLISH, RC5, RC6; archive `docs/archive/BACKLOG_DONE_2026-11-29.md`), except:
- [ ] **CM2-VIBE4 Full UI redesign** · plans · Depends: UIP. Full entry: `docs/BACKLOG_LATER.md`.

- [ ] **CM2-DECORPLACE Decor placement works like tree placement** (owner 2026-12-05 ~01:35; RC10 if done and green by Sun 2026-12-06 12:00 CET, else after the ad from `wip/CM2-DECORPLACE`) · L · Depends: none. Acceptance: plan `docs/plans/CM2-DECORPLACE.md` (current version on the branch). Full entry: `docs/archive/BACKLOG_OPEN_2026-12-05_SLIM21.md`.
  - Status 2026-12-05: Studio test running 2026-12-05 on wip/CM2-DECORPLACE @ d974984 (main merged, 1559/1559).
- [ ] **CM2-LAYOUT5 Layout mode a 5-year-old can use** (owner 2026-12-05 ~01:55; RC10 if done and green by Sun 2026-12-06 12:00 CET, else after the ad from `wip/CM2-LAYOUT5`) · L · Depends: CM2-DECORPLACE. Acceptance: plan `docs/plans/CM2-LAYOUT5.md` (current version on the branch). Full entry: `docs/archive/BACKLOG_OPEN_2026-12-05_SLIM21.md`.
  - Status 2026-12-05: plan docs/plans/CM2-LAYOUT5.md (planner-high, tier L, implementer-opus); phase 1 (tiles under light panels, outside tap, hint, big Done) independent of DECORPLACE, phase 2 (select first, reasons, glow) after DECORPLACE; branch wip/CM2-LAYOUT5 (being implemented in a worktree); phase 2 not COMMITTED by Sun 08:00 CET → phase 1 alone into RC10.
- [x] CM2-DECORBADGE Cooler "+X% customers" badge, done 2026-12-05 (code 73fb418, Studio batch PASS 2026-12-05; owner look check in "Studio-Test ausstehend"), see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05.md`
- [ ] **CM2-DECORBADGE-ART Cut and show the owner's badge picture** (Danach of PC-46; optional; RC10 only if the picture and the upload land before the freeze) · S · Depends: PC-46, CM2-DECORBADGE. Goal: the badge plate shows the owner's picture. Do: (1) rename the owner's PNG to `assets/ui/raw/icon_sheet_14.png` (raw stays untracked), add a `SOURCES` row (1×1, `names = ["decor_badge"]`) and `LAYOUTS["decor_badge"] = ("slice", (600, 200), (100, 60, 500, 140))` in `tools/ui/cut_raw.py`, run it, commit the cut; the reviewer tells the chat „Batch 14 geschnitten“ with the upload command; (2) after the owner's upload `lune run tools/ui/ui_assets.luau generate` writes `art_decor_badge`; no code change (CM2-DECORBADGE picks the key). Accept: `ui_assets.luau check` ok, `lune run tools/check.luau` PASS; Studio desktop: shop and crate badges show the picture, text readable, no overlap with the Limited pill; phone in the RC10 phone check (8).

- [x] CM2-PLACEBAR-CLOSE Placing bar closes when the last tree is placed, done 2026-12-05 (7e40d70), see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05.md`
- [ ] **CM2-PLACEGHOST Tree-shaped placement ghost** (owner 2026-12-05 ~01:45; RC10 if done and green by the freeze, else after the ad) · M · Depends: CM2-DECORPLACE. Acceptance: plan `docs/plans/CM2-PLACEGHOST.md` (on `wip/CM2-PLACEGHOST`). Full entry: `docs/archive/BACKLOG_OPEN_2026-12-05_SLIM21.md`.
  - Status 2026-12-05: code on `wip/CM2-PLACEGHOST` (458375d, Studio pending), merged with CM2-DECORPLACE into `test/batch3` (846c561).
- [x] CM2-STORMPLUS Stronger snowstorm, done 2026-12-05 (3156377; owner look and phone checks in "Studio-Test ausstehend"), see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05.md`
- [x] CM2-CHECKOUTCARRY Sold tree into the player's hands, cashier sales next to the counter, done 2026-12-05 (merge 34cc030), see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`
- [x] CM2-TUT5 Tutorial a five-year-old can follow, done 2026-12-05 (merge c124120), see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`
- [ ] **CM2-49T Record the owner's phone time for line 14** (Danach of PC-12; pick order: right after CM2-VIPID; RC10 scope, owner 2026-12-03 „tutorial soll noch in den release rein“) · S (docs only, no plan, no Studio run) · Depends: PC-12, CM2-TUT5 (done 2026-12-05, on `main`: PC-12's phone time now applies to the new TUT5 tutorial). Goal: the reviewer writes a PROGRESS.md entry "line 14 phone time (owner hand-test)" with the owner's time, device and remarks from the chat, and a status line under line 14. Accept: (a) the PC-16 pick is already in DECISION_LOG (2026-11-28); if the owner reports in chat that the game is published, the reviewer adds that date to that entry in the same commit; (b) time ≤ 3:00 → line 14 ticked and Gate A closed in the status header; time > 3:00 → line 14 stays open and the `planner` adds an M fix task right after line 14 (shorten the slowest step the owner names; delivery ETA and customer arrival values from `GameConfig` in the plan), placed at item 1 of the "1st Advent launch list", right after CM2-49T.
N6. **Launch order with art wiring.** After each launch-order task one art task whose Depends are met runs (MODEL rule 4). Gate C chain: all done except 21 CM2-G18 (readings), CM2-ARTREF (PC-1), 31 CM2-50, and 27b2 CM2-G9d-b and 27c CM2-32/33b (after the ad, Launch order item 3); then "After launch": 25a CM2-SPLIT-a → 25b → 25c → 22b CM2-UI-TPL (template repo only) → 32–37. Old chain verbatim: archive SLIM19.
   - CM2-SLIM before CM2-47 and CM2-48 (due rule) and whenever its due rule fires.
N7. **Owner actions outside a task**: the friends test (line 15, `docs/archive/FRIENDS_TEST.md`); liked/disliked UI screenshots for line 22a (optional; CM2-UI needs no image uploads). The group ID landed (PC-33 to PC-40).

**Gate A — core loop and friends test (target 2026-11-26)**
   - Probe scope (planner decision 2026-11-25, standing): H4 runs skip the Roblox `TouchGui` and judge the rail overlap rule on its shown buttons, not the transparent `Rail` ScrollingFrame box; a real button overlap stays a violation.
14. [ ] **CM2-49 Short guided tutorial** (RC10 scope, owner 2026-12-03; tutorial not delayed by CM2-SPAWNPOP) · M · Depends: CM2-N2, CM2-40; 49T. Full entry: `docs/BACKLOG_LATER.md`. Content superseded by CM2-TUT5 (owner 2026-12-05 ~01:45: a fresh save showed only "Sell 2 trees"); TUT5 is on `main` (2026-12-05, merge c124120); the line ticks when 49T records the phone time of the TUT5 tutorial (≤ 3:00).

**Gate B — Go/No-Go build (2026-11-28)**
21. [ ] **CM2-G18 Audio: HQ radio, music, effects, volume** (code done 2026-12-02, sounds pending owner pick + Studio; plan `docs/plans/CM2-G18.md`) · L (per-player volume is a new persisted profile field; `planner-high`) · Depends: CM2-40. Scope: effects and effects volume (music and its volume: CM2-MUSIC; the HQ radio: 0h CM2-RADIO1). Goal and Accept: plan `docs/plans/CM2-G18.md` (the old entry text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`).
22. [ ] **CM2-43 English-only strings and accessibility** · S · code, headless and desktop part done (be0adc9, 510a5c7); German locale and "+ N more" → CM2-RC10 live check (8) on the owner's phone (moved from 18a4 (h) 2026-12-03), which ticks this line. Full entry: archive.
22a. [ ] **CM2-UI Final UI redesign: own polished style** · M · split into 22a1–22a4 (planner 2026-11-27); ticked when all four pass (22a1, 22a2 done; open 22a3 through 22a3d, and 22a4). Full Accept (a)–(g), with the values of (b), (c), (e), (f) that 22a3d and 22a4 read: archive "Archived by CM2-BLIDX".
22a3. [ ] **CM2-UI3 Compact phone layouts** · M · part 1 done (plan `docs/plans/CM2-UI3.md`; (a), (c), (d)); (b) split into UI3D, UI3M (done) and UI3H; ticked when its phone readings pass (22a3d done 2026-12-02 by CM2-UIHALF: code done; its phone readings → CM2-RC10 live check (8), 2026-12-03). Full entry: archive.
22a4. [ ] **CM2-UIP Phone and tablet readings of CM2-UI** · S · Depends: PC-14 (tablet), CM2-UIHALF (absorbed UI3H); narrowed 2026-12-03 to the tablet part (phone part of the RC7 UI PASS by the owner's real-phone reading; the UIHALF and PLACEBAR phone boxes → CM2-RC10 live check (8)). Full entry: `docs/BACKLOG_LATER.md`.
22b and 25a–25d, SLIM11 (after launch): full entries in `docs/BACKLOG_LATER.md`.
22b. [ ] **CM2-UI-TPL Swarve UI pack as an optional add-on in the template repo (`C:\Users\valen\OneDrive\Dokumente\roblox-game-template`)** · M · Depends: SPLIT-c. Full entry: `docs/BACKLOG_LATER.md`.
- 25a. [ ] **CM2-SPLIT-a Split Localization and WorldService** · M · Depends: CM2-50a. Full entry: archive.
- 25b. [ ] **CM2-SPLIT-b Split main.server, CustomerNpcService and StudioTestService** · M · Depends: CM2-SPLIT-a. Full entry: archive.
- 25c. [ ] **CM2-SPLIT-c Split CompanyStateService, BusinessState and their tests** · L (`planner-high`; save, money and inventory paths) · Depends: CM2-SPLIT-b. Full entry: archive.
- 25d. [ ] **CM2-SPLIT-d Split the other Luau files over 800 lines** · M · Depends: SPLIT-c. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-SLIM11 Protocol actions no code sends** · L · Depends: launch. Full entry: `docs/BACKLOG_LATER.md`.

**Gate C — December scope by Sun 2026-12-06, in CM2-RC10** (owner 2026-12-02, second decision; 12-13 briefly): notes and full entries in `docs/BACKLOG_LATER.md` (CM2-SLIM run 13, 2026-12-02).
27b2. [ ] **CM2-G9d-b Checkout stations 2 and 3** · L + MODEL · Depends: G9d-a, STAFF2. Full entry: `docs/BACKLOG_LATER.md`. wip: `wip/CM2-G9d-b` @ 0ed3fe0, schema 31, not merged (Launch order item 3, step 2).
27c. [ ] **CM2-32/33b Free HQ move in layout mode** (OWNER DECIDED) · L (`planner-high`) · Depends: CM2-32/33a, CM2-G9c, CM2-G9d-b, CM2-STAFF2. Full entry: `docs/BACKLOG_LATER.md`. wip: `wip/CM2-32-33b` @ f2c10e4 (stacked on G9d-b), schema 32, not merged (Launch order item 3, step 3).
27d. [ ] **CM2-32/33c Decorate inventory search, clear all and stock zones** · L · Depends: CM2-32/33a. Full entry: `docs/BACKLOG_LATER.md`.
31. [ ] **CM2-50 Final integration and regression** · S · Depends: everything done before. Accept: full Studio script PASS on the release commit, recorded in PROGRESS.md. **Status 2026-12-04 (latest, after CM2-BUS Amendment 1):** full run 110/111 at 89a8a04 (src and tests identical to 08b3e61; Studio a854a9ef, real Rojo sync, 2683 s); steps 101, 102, 103 PASS (bus fixed); only FAIL 37 NPC_WALK `visit:3 snapped 1 time(s): WalkingToCar@(15.1,32.7)->(17.0,33.0)`, solo 0/3 snaps (3 x `only {"37"}` 14/14), so the known flake CM2-NPCSNAP (`later`, not pulled before the freeze, owner ruling via the base chat); not ticked, CM2-RC10 repeats the full run on the release commit. Older statuses (2026-12-03: 108/108 at ab097a4 after CM2-50FIX; 100/108 at 4a0a558; 107/108 at 17c40bf): archive SLIM19.

**Bus and VIP guest (owner 2026-12-03 ~22:30; order: Launch order item 1f; RC10, after CM2-TRAFFIC, before CM2-50):**
- [x] CM2-VIPID Set the VIP Guest product ID, done 2026-12-05, see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05.md`
- [x] CM2-EVENTART Cut and wire the Batch-13 event pictures, done 2026-12-04, see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05.md`

**Owner decisions ~18:30 and ~19:10 (2026-12-04; DECISION_LOG "decor economy rework" and "cheaper Robux cash products"; PRICES and DECORECON-a in RC10 if done and green by the freeze, else the first post-ad update; never half-merged):**
- [x] CM2-PRICES Cheaper Robux cash products, done 2026-12-05, see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05.md`
- [x] CM2-DECORECON-a Cash decor price ladder and "+X% customers" on every decor card, done 2026-12-05, see archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05.md`
- [ ] **CM2-DECORECON-m Nine premium decor models** · MODEL · Depends: CM2-RC10 published. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-DECORECON-b Robux decor half: 9 premium decorations** · L · Depends: CM2-DECORECON-a, CM2-DECORECON-m; merge order step (1b). Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-DECORECON-ID Enter the 9 premium decor product IDs** · S · Depends: PC-44, CM2-DECORECON-b merged. Full entry: `docs/BACKLOG_LATER.md`.

**MODEL tasks** (rules, done list, CM2-ARTREF, CM2-44, owner requests 2026-11-26 incl. CM2-13D): full text in `docs/BACKLOG_LATER.md`.
- [ ] **CM2-ARTREF Look check of the modelled art against the reference screenshots** · MODEL · Depends: PC-1. Full entry: `docs/BACKLOG_LATER.md`.

**After launch**, unapproved owner ideas and the **Version 2 update**: full text in `docs/BACKLOG_LATER.md`.
32. [ ] **CM2-R4 Strict Luau types for all of `src/shared`** · S · Depends: the Roblox definitions file in CI. Full entry: `docs/BACKLOG_LATER.md`.
33. [ ] **CM2-GAMEPAD Gamepad support** (PRODUCT_SPEC: after launch) · M · Depends: none. Full entry: `docs/BACKLOG_LATER.md`. wip: `wip/CM2-GAMEPAD` @ 69722e3, not merged (Launch order item 3, step 1).
33a. [ ] **CM2-GAMEPAD2 Gamepad cursor for layout mode** · M · Depends: CM2-GAMEPAD (merged). Full entry: `docs/BACKLOG_LATER.md`.
34–35, 37, 37c, 39, 40, 44. Dropped or moved (owner 2026-12-03, two DECISION_LOG entries; CM2-V2-PDC replaced by CM2-DECORECON-b): IDs and lines verbatim in archives SLIM19 and SLIM21.
36a. [ ] **CM2-G17a Season pass core: Stars, profile field, free-track claim** · L · Depends: CM2-G17, CM2-32/33b merged. Full entry: `docs/BACKLOG_LATER.md`.
36b. [ ] **CM2-G17b Season pass panel and rail button** · M · Depends: CM2-G17a. Full entry: `docs/BACKLOG_LATER.md`.
36c. [ ] **CM2-G17c "Snowfall Lantern" season decor model** · MODEL · Depends: CM2-G17. Full entry: `docs/BACKLOG_LATER.md`.
36d. [ ] **CM2-G17d Season pass premium track and Skip tier** · L · Depends: CM2-G17a, CM2-G17b, owner approval and product IDs. Full entry: `docs/BACKLOG_LATER.md`.
37a. [ ] **CM2-47D1 Confirm gamepass ownership before granting** · L · Depends: CM2-50. Full entry: `docs/BACKLOG_LATER.md`.
37b. [ ] **CM2-LOC13 Add the remaining Roblox auto-translation languages** · S · Depends: launch, B5.5. Full entry: `docs/BACKLOG_LATER.md`.
37d. [ ] **CM2-NPCSNAP Customer snaps at the queue corner** · L · Depends: CM2-RC4. Full entry: `docs/BACKLOG_LATER.md`.
38. [ ] **CM2-V2-SPT Robux special trees orderable** · L · Depends: CM2-SUP, CM2-G9d-a. Full entry: `docs/BACKLOG_LATER.md`.
45. [ ] **CM2-V2-QSKIP Skip a quest for 5 Robux** · M (Robux) · Depends: CM2-G11. Full entry: archive.
46. [ ] **CM2-GROUPXFER Transfer the experience to the community NugatIndustries** · S · Depends: after the ad. Full entry: `docs/BACKLOG_LATER.md`.
47. [ ] **CM2-NOTIFY Send experience notifications** · L · Depends: PC-32, CM2-ONB5. Full entry: `docs/BACKLOG_LATER.md`.
48. [ ] **CM2-SEASON2-D Post-Christmas season design** · L · Depends: CM2-RC10 published. Full entry: `docs/BACKLOG_LATER.md`.
48a. [ ] **CM2-SEASON2-a Season switch and goods catalog core** · L · Depends: CM2-SEASON2-D. Full entry: `docs/BACKLOG_LATER.md`.
48b. [ ] **CM2-SEASON2-b Winter goods models** · MODEL · Depends: CM2-SEASON2-D. Full entry: `docs/BACKLOG_LATER.md`.
48c. [ ] **CM2-SEASON2-c Winter decor, New Year events and winter UI pictures** · M · Depends: CM2-SEASON2-a, CM2-SEASON2-b. Full entry: `docs/BACKLOG_LATER.md`.
49. [ ] **CM2-REBIRTH Rebirth: reset the market for a permanent cash bonus** · L · Depends: CM2-RC10 published, CM2-SEASON2-D. Full entry: `docs/BACKLOG_LATER.md`.
50. [ ] **CM2-DELIVERY Tree delivery van to village houses** · L · Depends: CM2-SEASON2 and CM2-REBIRTH merged. Full entry: `docs/BACKLOG_LATER.md`.
51. [ ] **CM2-VISIT Visit and rate other players' markets, rating leaderboard** · L · Depends: CM2-SEASON2 and CM2-REBIRTH merged. Full entry: `docs/BACKLOG_LATER.md`.
52. [ ] **CM2-WF-HEADLESS Headless Studio tests for the pure-logic runner steps** · L · Depends: step 1 none (docs-only spike, fallback work); step 2 PC-48, CM2-RC10 published. Full entry: `docs/BACKLOG_LATER.md`.
53. [ ] **CM2-WF-UIART 9-slice art rules and Image-type UI upload** · M · Depends: CM2-RC10 published. Full entry: `docs/BACKLOG_LATER.md`.
54. [ ] **CM2-WF-ART3D ProceduralModel and generate_mesh for the winter goods** · M · Depends: CM2-SEASON2-D (design on `wip/CM2-SEASON2-D`); before CM2-SEASON2-b. Full entry: `docs/BACKLOG_LATER.md`.

### Owner inputs that unblock tasks
Open PC entries, their order and Danach: header "Für dich am PC" and section "Für den Owner am PC". Open owner decision: CM2-G17d premium track and Skip tier and their prices. Optional owner inputs: friends-test players (line 15), liked/disliked UI screenshots in `docs/art/ui-reference/` (22a); the video/trailer idea waits for owner OK. Resolved PC entries: `Erledigt`.

## Milestone gates
- P0: tools, unit tests, safe persistence and network foundation.
- P1: order -> delivery -> display -> NPC checkout -> rejoin playable in Studio.
- P2: realistic demand, customer behavior and staff automation.
- P3: upgrade/decor/quests/analytics implemented and persisted.
- P4: shared company, UI, input and localization verified.
- P5: original art polish, seasonal event, security and QA; no release without approval.
