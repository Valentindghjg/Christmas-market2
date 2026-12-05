# Claude Code — development backlog
Updated: 2026-12-05 (CM2-SLIM run 22: ticked lines and done text to `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM22.md`). Earlier updates: archives SLIM22, SLIM21, SLIM19, git history.
**hasseln picks from `docs/BACKLOG_INDEX.md`** and then reads only the chosen task's entry (`grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md`; a stub line here ending "Full entry: `docs/BACKLOG_LATER.md`" means the full entry is there). Index rule: "How to work".
Für dich am PC: **Open PC entries, in this order (section below):** **Now, before the freeze Sun 2026-12-06 ~12:00 CET (owner 2026-12-05 ~10:45: post-ad tasks before the ad):** PC-44 (9 premium-decor developer products; owner ~11:15: the 6 other "Coming soon" Robux products, 2 special trees, 3 event trees and the event pack, follow once you confirm their prices); PC-54 (upload of the 9 event trees from `wip/CM2-EVENTROBUX-m` @ 757a55e; they reach RC10 only if uploaded and the event products are confirmed before the freeze, else "Coming soon" into the next update); PC-50, PC-42 and PC-41 (model uploads) are done (Erledigt, owner 2026-12-05); **whenever convenient (SEASON2 merges last, visible from 2026-12-26; upload by Thu 2026-12-17):** PC-51 and PC-52 (16 winter goods; entries copied from `wip/CM2-SEASON2`); then PC-12 (tutorial time on the phone with the CM2-TUT5 tutorial, now on `main`; owner 2026-12-05), PC-14 (tablet in the Studio emulator, during the run that picks CM2-UIP), PC-1 (reference screenshots), PC-29 (25 decorations; answer only if no), PC-32 (notification text and Open Cloud key), PC-46 (optional ChatGPT badge picture, by Sun 10:00 for RC10); **Not tonight:** PC-48 (Open Cloud key, private test place and your OK for test uploads there; CM2-WF-HEADLESS step 2), PC-49 (decision only: OpenAI image API script on your own account and billing). **At the RC10 publish you change 7 Robux prices in the Creator Hub (CM2-PRICES; never before, the live RC7 would show wrong prices): steps in CM2-RC10 (c).** PC-33, PC-36, PC-39, PC-43 and PC-45 are done (Erledigt). **Release plan:** your ad runs Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET; code freeze Sun ~12:00 CET; you publish CM2-RC10 from the one Studio place by about 17:00 CET with "Restart servers for updates" (RELEASE_CHECKLIST B6b; only while `git status --short src tests assets/art default.project.json` is empty); not green and merged at the freeze ships in the next update, during the ad only hotfixes. Details: Gate C, CM2-RC10 and DECISION_LOG "one release before the ad"; Hub steps B7. Full wording of this line: archive SLIM21.
Status: **launched, public (16+) since 2026-11-29**: live version 320 = RC7 `8033c74` (place 92354134900807, universe 10777859950; DECISION_LOG 2026-11-29 "Released"); the duplicate universe 10779671861 is private. Every task lands on `main` as an update the owner publishes per RELEASE_CHECKLIST B6b. Binding order = "Launch order"; pick order = the index.
- Open in Gate A: only line 14 (phone time: PC-12 → CM2-49T). Open PC entries: the section below, in its order. Done PC entries: "Erledigt" below.
- **Release process (owner 2026-11-29):** exactly one Studio experience (place 92354134900807); the owner publishes it after the B6b checks; no release files, no `release.project.json` publish, no worktrees. Test code from `default.project.json` is inert live (code reading, DECISION_LOG 2026-11-29). While the owner runs B6b, agents leave the working tree alone (no checkout, reset or stash).
- **Next run** (planner 2026-12-05, owner ~10:45 "post-ad tasks before the ad" and ~11:15 "Coming soon Robux items before the release"; earlier wording: archive SCOPE): the render/real-click batch ran 2026-12-05 (A3 merged to `main` 9893bbc; LAYOUT5 and DECORPLACE real-click items PASS, PLACEGHOST items and the glow look and phone touch stay queued); first the two tier S follow-ups CM2-DECORPLACE-BARPATH and CM2-OFFERFIX; then hasseln step 1 checks the open PC entries and picks from `docs/BACKLOG_INDEX.md`: the RC10 merge chain of Launch order item 3 ((0) A3 tap fix, DECORECON-b/-ID, V2-SPT with FIRSMALL-B, EVENTROBUX, GAMEPAD, G9d-b, 32/33b, REBIRTH, SEASON2 last; BREAKART2 rides along), the PC-gated rows as soon as their PC entry is resolved; **at the code freeze Sun 2026-12-06 about 12:00 CET hasseln stops picking and runs CM2-RC10**; what is not merged by then waits on its wip branch for the next update. Schemas in turn: 31 G9d-b, 32 32/33b, 33 REBIRTH (shift by one each if V2-SPT or EVENTROBUX needs a bump); next free schema 34.
- Owner decisions in force: reduced launch scope per Go/No-Go (2026-11-28); no Swarve pack in the game, it stays an optional template add-on 22b (2026-11-26); FPS measurements and captures gate no tick (2026-11-25).
- Hygiene: CM2-SLIM runs moved older done text and the entries of later tasks to `docs/archive/` and `docs/BACKLOG_LATER.md` (RC9 there means CM2-RC10; the stub Depends here win). GitHub issues stay open until the owner closes them.

## Für den Owner am PC
Blockers only the owner can resolve (Studio, Rojo plugin, access, tools, decisions). The `planner` writes them during `hasseln` in the format of `.claude/skills/hasseln/SKILL.md`; the next run checks each `Prüfen` first, then starts its `Danach` task.

### PC-44 9 Entwicklerprodukte Premium-Deko anlegen (CM2-DECORECON-b)
- Status: erledigt 2026-12-05 (die 9 Produkte vom Owner im Dispatcher-Chat bestätigt, IDs in `CREATED_IDS` auf `main`, Studio-`GetProductInfo` der 9 PASS); offen nur dein Live-Testkauf eines Teils im RC10 live check (8).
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

### PC-54 Upload der 9 Event-Bäume (CM2-EVENTROBUX-m)
- Status: offen (jetzt, vor dem Freeze So 2026-12-06 ~12:00 CET; du musst am PC sein)
- Art: sonstiges
- Problem: Die 9 Event-Baum-Modelle (CandlelightFir, StarlightSpruce, SnowberryPine je Small/Medium/Large) liegen fertig als Quelle in `assets/art/source/Trees/<Art>/<Größe>/` auf `wip/CM2-EVENTROBUX-m` (`757a55e`); den Upload führen die Agenten nicht aus (DECISION_LOG 2026-12-03, wie PC-42 und PC-50). Die Bäume kommen nur mit RC10 live, wenn sie hochgeladen sind und du die Event-Produkte vor dem Freeze (So 12:00 CET) bestätigt hast; sonst bleiben sie „Coming soon“ bis zum nächsten Update.
- Deine Schritte:
  1. Jetzt PowerShell öffnen.
  2. Diese Zeile einfügen und ausführen:
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\eventrobux-m wip/CM2-EVENTROBUX-m; cd .claude\worktrees\eventrobux-m; foreach ($a in "CandlelightFir","StarlightSpruce","SnowberryPine") { foreach ($g in "Small","Medium","Large") { lune run tools/art/art.luau build "Trees/$a/$g" } }`
     Meldet Git, dass `wip/CM2-EVENTROBUX-m` schon in einem anderen Ordner ausgecheckt ist: statt `git worktree add …` mit `cd` in den genannten Ordner wechseln, `git pull` ausführen und nur die `foreach`-Schleife ausführen.
  3. Im Chat schreiben: „PC-54 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: auf `wip/CM2-EVENTROBUX-m` existieren die 9 Dateien `assets/art/rbxm/Trees/{CandlelightFir,StarlightSpruce,SnowberryPine}/{Small,Medium,Large}.rbxm`, und jede der 9 `asset.json` unter `assets/art/source/Trees/<Art>/<Größe>/` hat einen gefüllten `upload`-Block mit `modelAssetId`.
- Blockiert: CM2-EVENTROBUX (Event-Bäume live)
- Danach: CM2-EVENTROBUX-m: der Reviewer führt `art.luau verify` aus (0 pending, 0 failed), committet die `.rbxm`-Dateien und `upload`-Blöcke auf dem Zweig, trägt die Asset-IDs in `docs/MODEL_INTEGRATION.md` ein und pusht; Merge mit CM2-EVENTROBUX (Launch order Punkt 3, Schritt 3)
- WIP-Branch: wip/CM2-EVENTROBUX-m @ 757a55e
- Seit: 2026-12-05, hasseln

### PC-51 Acht Winter-Waren-Modelle hochladen (CM2-SEASON2-b1)
- Status: offen (jederzeit, wenn es dir passt; SEASON2 kommt als Letztes der Merge-Reihenfolge und zeigt sich erst ab 2026-12-26; Upload bis Do 2026-12-17)
- Quelle: Kopie vom Zweig `wip/CM2-SEASON2` @ a52974a (dort steht der Eintrag noch mit „nach dem RC10-Publish“); hier auf `main`, damit du ihn heute siehst; Zeitpunkt an den neuen Umfang angepasst
- Art: zugriff
- Problem: Die 8 Winter-Waren (Brennholz, Wollschal, Schneeschaufel, Holzschlitten, Strickhandschuhe, Schneestiefel, Schlittschuhe, Schneeschuhe) liegen fertig als Quelle auf `wip/CM2-SEASON2` (Waren 1-4 `d31aca6`, 5-8 `b29ba31`); den Upload führen die Agenten nicht aus (DECISION_LOG 2026-12-03, wie PC-42). Der A1-Fix in Normalize (`5483f89`) ist schon auf dem Zweig: der Build blendet das WrapOverlay-Teil aus, du musst daran nichts tun. Ohne Upload verkauft der Winter-Markt ab 2026-12-26 keine Waren.
- Deine Schritte:
  1. Wann es dir passt PowerShell öffnen (nach PC-44).
  2. Diese Zeile einfügen und ausführen:
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\season2 wip/CM2-SEASON2; cd .claude\worktrees\season2; foreach ($g in "FirewoodBundle","WoolScarf","SnowShovel","WoodenSled","KnitMittens","SnowBoots","IceSkates","Snowshoes") { lune run tools/art/art.luau build "Goods/$g" }`
     Meldet Git, dass `wip/CM2-SEASON2` schon in einem anderen Ordner ausgecheckt ist: statt `git worktree add …` mit `cd` in den genannten Ordner wechseln und nur die `foreach`-Schleife ausführen.
  3. Im Chat schreiben: „PC-51 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: auf `wip/CM2-SEASON2` existieren die 8 Dateien `assets/art/rbxm/Goods/*.rbxm`, und jede der 8 `asset.json` hat einen `upload`-Block mit `modelAssetId` und `"version": 2`.
- Blockiert: CM2-SEASON2-c (`WinterEnabled`)
- Danach: CM2-SEASON2-b1: der Reviewer führt `art.luau verify` aus (0 pending, 0 failed), committet die `.rbxm`-Dateien und `upload`-Blöcke auf dem Zweig, trägt die Asset-IDs in `docs/MODEL_INTEGRATION.md` ein und pusht.
- WIP-Branch: wip/CM2-SEASON2
- Seit: 2026-12-05, planner

### PC-52 Acht Winter-Waren-Modelle 9-16 hochladen (CM2-SEASON2-b2)
- Status: offen (jederzeit, wenn es dir passt; SEASON2 kommt als Letztes der Merge-Reihenfolge und zeigt sich erst ab 2026-12-26; Upload bis Do 2026-12-17)
- Quelle: Kopie vom Zweig `wip/CM2-SEASON2` @ a52974a (dort steht der Eintrag noch mit „nach dem RC10-Publish“); hier auf `main`, damit du ihn heute siehst; Zeitpunkt an den neuen Umfang angepasst
- Art: zugriff
- Problem: Die Winter-Waren 9-16 (Winterjacke, Rodel, Ski-Set, Snowboard, Wunderkerzen-Box, Raketenbündel, Feuerwerksfontäne, Große Feuerwerksbatterie) liegen als Quelle auf `wip/CM2-SEASON2` (Waren 9-12 `106c714`, 13-16 `46e862a`); den Upload führen die Agenten nicht aus (DECISION_LOG 2026-12-03, wie PC-51). Ohne Upload verkauft der Winter-Markt ab 2026-12-26 nur die Waren 1-8.
- Deine Schritte:
  1. Wann es dir passt PowerShell öffnen (gern direkt nach PC-51).
  2. Diese Zeile einfügen und ausführen:
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\season2 wip/CM2-SEASON2; cd .claude\worktrees\season2; foreach ($g in "WinterJacket","Toboggan","SkiSet","Snowboard","SparklerBox","RocketBundle","FireworkFountain","FireworkBattery") { lune run tools/art/art.luau build "Goods/$g" }`
     Meldet Git, dass `wip/CM2-SEASON2` schon in einem anderen Ordner ausgecheckt ist (z. B. von PC-51): statt `git worktree add …` mit `cd` in den genannten Ordner wechseln, `git pull` ausführen und nur die `foreach`-Schleife ausführen.
  3. Im Chat schreiben: „PC-52 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: auf `wip/CM2-SEASON2` existieren die 8 Dateien `assets/art/rbxm/Goods/<Ware>.rbxm` der Waren 9-16, und jede der 8 `asset.json` hat einen `upload`-Block mit `modelAssetId` und `"version": 2`.
- Blockiert: CM2-SEASON2-c (`WinterEnabled`)
- Danach: CM2-SEASON2-b2: der Reviewer führt `art.luau verify` aus (0 pending, 0 failed), committet die `.rbxm`-Dateien und `upload`-Blöcke auf dem Zweig, trägt die Asset-IDs in `docs/MODEL_INTEGRATION.md` ein und pusht.
- WIP-Branch: wip/CM2-SEASON2
- Seit: 2026-12-05, planner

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

#### Erledigt

- PC-50, PC-42 and PC-41 (2026-12-05): uploads done by the owner ("alle modelle sind hochgeladen"); PC-50 models and IDs are committed on `wip/CM2-DECORECON-b`; the reviewer commits the `.rbxm` files and IDs on the wip branches; entry text verbatim: archive SCOPE.
- PC-39 (2026-12-05), PC-45 (2026-12-05), PC-43 (2026-12-04), PC-33 to PC-40 (2026-12-03), PC-24, PC-28, PC-20, PC-30, PC-22, PC-27, PC-26, PC-25, PC-15, PC-23, PC-21, PC-18, PC-19, PC-2 to PC-11, PC-13, PC-16, PC-17 are resolved or obsolete; their lines and text: archives `BACKLOG_DONE_2026-12-04_to_2026-12-05.md`, SLIM19, SLIM18, `BACKLOG_DONE_2026-12-03_FEEDBACK.md`, SLIM15, SLIM13 and older.


## Studio-Test ausstehend
Queue of tasks whose Studio playtest is deferred to the next batch run (skill `cm2-task`, step 3). The reviewer adds entries and removes each one after its batch steps pass. "(PC-22)" marks desktop readings (viewport 1564x730, runnable); phone steps ("RC10 phone") go to the owner's real-phone check (8) of CM2-RC10 after the publish (owner 2026-12-03); World screenshots stay BLOCKED (`screen_capture` renders the 3D world black); UI readings work. PASS evidence and the full intro: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`, `_SLIM14.md`, `_SLIM15.md` and PROGRESS.

- **CM2-GAMEPAD** (wip, branch `wip/CM2-GAMEPAD`, not merged before RC10, plan `docs/plans/CM2-GAMEPAD.md`, headless 1622/1622 after `main` cf7f9e3 merged in): the Amendment 2 re-test PASSED 4/4 at bde1975 (1564x730, 2026-12-05: GP2b, Quests hints, hint position with the corrected expectation, LayoutTile; GP1, GP3 and GP3b PASSED at 69169eb). Still open before the merge to `main`: only the smoke run at the new merge SHA (it BLOCKED at bde1975 because that build lacked DECORECON-b while the runner's save "Playtest A" holds DecorSnowGlobe; run it on the merged build). The 1920x1080 readings and the real-controller checks (R2, L1, B, D-pad down at the Lot Manager's bottom edge jumps to the tiles, mid-panel it only moves) are in the RC10 live check (8) below. Remove after the smoke run passes and the branch is merged.
- **Render/real-click batch on main** (CM2-DECORPLACE 7be5c30, CM2-PLACEGHOST 458375d, CM2-LAYOUT5 0129752; merged to `main` 2026-12-05 ~10:00 on hook evidence, base-chat ruling, PC monitor off; main @ 40dc691 = `test/batch4` 7bd0b5d for src and tests, 1599/1599, runner 25/25). **A3 re-test 2026-12-05 at 9893bbc (real mouse, smoke + 92c 16/16): LAYOUT5 (c) real click on own decor selects it (pickKind Own, prompts off), (d) stand/radio click Fixed with layout open, pad Ground, exit restores prompts, Quests/Shop panels end at y 578 above the tile top 590, real tile click opens layout, DECORPLACE crate-click guard and a real Place! click (lastConfirm button), ground clicks, Advent/Quests not clipped: PASS. FAIL: real mouse from a green lot spot to the Place! button crosses red lot ground, so Place! ends disabled: CM2-DECORPLACE-BARPATH. Still queued: PLACEGHOST items, the glow look (pulse values 0.23-0.72 faint on screen) and the phone touch as RC10 live check (8) items.** Unchecked at Sun 2026-12-06 11:00: goes to the CM2-RC10 live check (8). Original priority list (LAYOUT5/DECORPLACE parts PASS above): (1) LAYOUT5 real taps (owner complaint "ich kann nichts antippen"): a real click on the Layout tile with Quests open; real taps on decor in layout mode; outside-tap close and drag-doesn't-close; the camera reaching Overhead and `tapat`; the glow pulse; the big green Done by real click. (2) DECORPLACE: bar hover (A2 fix, logic verified only), Turn, Place! and a ground click. (3) PLACEGHOST: mouse follow, size switch, row of 10, auto-close by real clicks. (4) Screenshots of the ghost, the glow and the layout bar; phone 844x390 by touch (also LAYOUT5 steps 1-3, 5-7). BLOCKED so far: LAYOUT5 save-picker case (no hook). Evidence so far (hooks only): batch3 846c561 DECORPLACE A1/A2 and PLACEGHOST logic and art PASS (runner 22/22); batch4 7bd0b5d runner 25/25, LAYOUT5 A2 PASS (tiles under Quests/Shop/Lot Manager, heavy panels and tray hide them, hit reasons, hint, Done 240 vs 160 px, select first, Move, back); DECORPLACE run d974984 9 PASS, step 3 bar hover FAIL fixed by A2. Plans: `docs/plans/CM2-DECORPLACE.md` (Playtest 1-10), `CM2-PLACEGHOST.md` (Playtest 1-10), `CM2-LAYOUT5.md` (Studio steps 1-8).
- **RC10 live check (8) residuals of ticked tasks** (moved verbatim 2026-12-05 by the planner, size; still open): STORMPLUS, DECORBADGE, PLACEBAR-CLOSE, RECEIPTCAP, FAVPROMPT, INVITE, VIP, BUS, TRAFFIC, NETSELF, EVENTART, VIPLOOK, COMMBOOST, ADVNEW, DECOPICS, OWNEDART, ADVRULES, ADVREVEAL, WBCARD, HUDTILE10, G9d-c, SPAWNPOP, LAYOUTCAM, LAYOUTFIX, ANALYTICSBARS, NETANIM, PRICES, DECORECON-a, 32/33a, G9d-a, DECORECON-b (Shop.Prompt purchase dialog cancel needs a real click, skipped 2026-12-05; plus the owner's live test purchase of one decor, PC-44): full items and hotfix switches in `docs/archive/BACKLOG_OPEN_2026-12-05_RC10LIVE.md`; the planner copies them into PC-31 (CM2-RC10 (c)); a FAIL there becomes a fix task or the named switch-off hotfix. GAMEPAD (real controller, plan Amendment 2: R2 decor place, L1/R1 rotate, B back; D-pad down at the Lot Manager bottom edge jumps to the tiles, mid-panel it only moves; hint positions at 1920x1080).
- **CM2-TUT5 and CM2-CHECKOUTCARRY residual** (ticked 2026-12-05; batch2 rendered no frames: no screenshots, no real clicks): open, in the CM2-RC10 live check (8) and the next Studio batch with rendering: (a) TUT5 phone run <= 3:00 on a fresh save (owner, real phone; PC-12 then 49T record it); (b) TUT5 OBSERVATION: the goal card stayed hidden 12 s after Done and showed only after `goalcard settle`; it may be the missing render frames or a real bug: owner check that the goal card appears after the tutorial ends, re-check in the next batch with rendering; (c) TUT5 and CHECKOUTCARRY screenshots (tutorial pointer and trail, the tree in hand, the counter spot) in the next rendering batch; (d) CHECKOUTCARRY look: the sold tree appears in the hand and, with full hands or a Cashier, next to the counter; (e) flake note: runner step 41 failed once in a separate setup pass ("visit:281 not CheckingOut within 15 s (Queued)") and passed in 4 other runs; watch it like step 37, no task filed.
- **RC10 merge chain wip branches** (not on `main`; Launch order item 3 names each branch, SHA, schema and Studio test, in its order; each merge needs its Studio test before the push to `main`): FIRSMALL-B step 64 with V2-SPT (PC-42 done); EVENTROBUX steps 51e, 51c, 51s, 52, 53 (`wip/CM2-EVENTROBUX` @ a11fa19; the trees after PC-54); GAMEPAD smoke run only (Amendment 2 re-test PASSED 4/4; `wip/CM2-GAMEPAD` with `main` cf7f9e3 merged in); G9d-b step 104 and 32/33b step 105, plus a full run; REBIRTH step 106, smoke and a full run; BREAKART2 L3 step 45 (PC-41 done); SEASON2 step 108 (renumbered) plus a full run. Previous line: archive SCOPE.

- **Watch: step 37 NPC_WALK snap (flaky)**: full run 2026-12-04 and the CM2-50 full run (110/111 at 89a8a04) each snapped once in WalkingToCar@(~15,32.7)->(17.0,33.0), 0/3 solo reruns. Owner ruling: no fix before the freeze, CM2-NPCSNAP stays `later`, CM2-RC10 repeats the full run.
- **CM2-SUPPROWS**: phone 844x390 (emulator, else CM2-RC10 phone check (8)): `Picture` 42, text 15, `TextFits` true, buttons >= 44 px, all text >= 12 px.
- **CM2-41CASH NOTE path** (plan `docs/plans/CM2-41CASH.md`): the `NOTE 41 cash outside the checkouts` line was never printed (no claimable reward in R2); see it in any later run where a quest is claimed; no dedicated run.
- **CM2-GOALPOP** (plan `docs/plans/CM2-GOALPOP.md` + Amendments): open plan Playtest steps 3-5 on desktop 1564x730 (3 rejoin: during the welcome toast `blockers.toast` true and `visible` false, afterwards `goalcard` `pop.key` `ladder:<step>` or `quest:<period>:<slot>`, `pop.remaining` > 0; 4 step 90 hold: `goalcard settle` keeps the ONB4 values; 5 fresh save: hint bar and arrow, card hidden, after the tutorial the card pops once and `questbadge` `shown` true; Quests opened/closed 20 times keeps one `AlertBadge`, badge inside the tile) and the phone 666x374 badge (>= 24 px at the tile corner, `probe ""` 0) in the RC10 phone check (8). Full wording: archive SLIM18.
- **CM2-35b** (plan `docs/plans/CM2-35b.md`): open: step 2 (sell one tree, `analyticsdiff week` diffs 0 and soldToday +1; sale helpers are runner-internal, BLOCKED), the Analytics screenshot, phone 666x374 (range buttons >= 44, bars and rows inside the page) in the RC10 phone check (8).
- **CM2-SHOPSCROLL** (plan `docs/plans/CM2-SHOPSCROLL.md` + Amendments 1 and 2): plan step 6 phone 666x374 (buttons >= 44, one card row visible, touch-drag top to Coming soon, open/close 20 times keeps `Product_*`, `Header_*`, `Grid_*` counts stable), step 7 "Loading..." and Buy error status above `Header_Starter` with F9 clean, screenshots, SHOPART6 (d) pictures (Studio UiSkins 150/150 TimedOut is known; RC10 live check (6)). Full wording: archive SLIM18.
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

Runs: 1-22 from 2026-11-25 to 2026-12-05 (`git log --grep CM2-SLIM`; run list with archives verbatim in archives SLIM21 and SLIM22; latest archives `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM22.md`, `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`, `docs/archive/BACKLOG_OPEN_2026-12-05_SLIM21.md`, `docs/archive/DECISION_LOG_2026-12-03.md`). 2026-12-05 run 22: backlog 80,691 to ~77.9 KB (the 10 ticked lines and done text moved to archive SLIM22).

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
0e-0i, 1a-1f, 2b. Done (launch items 0e-0i, the owner-feedback batches of 2026-12-03 except CM2-49T, the RC10 wip exception VIPID/DECORECON-a/PRICES): lines verbatim in `docs/archive/BACKLOG_DONE_2026-12-05_SCOPE.md`.
1. **Pick order to the freeze** (planner 2026-12-05, owner ~10:45; previous line: archive SCOPE): the render/real-click batch finishes first; then the RC10 merge chain of item 3 in its order, with the PC-gated rows CM2-DECORBADGE-ART (PC-46), **CM2-49T** (PC-12; a time > 3:00 files an M fix task right after line 14), **22a4 CM2-UIP** (PC-14), **CM2-ARTREF** (PC-1) taken as soon as their PC entry is resolved; readings rows (G18, 49, 43, UI3, UI, VIBE4) are ticked by their readings, no pick; **CM2-50** and **CM2-RC10** at the freeze (Sun 2026-12-06 about 12:00 CET; RC10 repeats the full run on the cut SHA). Any M fix task filed for a FAIL goes right after the failing line. The friends test (line 15) stays optional.
2. Then **Gate C** (N6): owner 2026-12-02: the whole December scope (Gate C through CM2-50; rows `later` and `owner` excluded) is the target for CM2-RC10 on Sun 2026-12-06; since owner 2026-12-05 ~10:45 the merge chain of item 3 is in it too; what misses the freeze ships in the next update. Done history: archive SLIM21.
2a. **Owner feedback 2026-12-05 ~01:35-~01:55**: open only CM2-DECORBADGE-ART (PC-46); the rest is done and merged (line verbatim: archive SCOPE).
3. **RC10 merge chain** (owner 2026-12-05 ~10:45 „die aufgaben fur nach der werbung sollen noch fur vor der werbung sein“ and ~11:15 „alles, was man für Robux kaufen kann, wo steht Coming Soon, das soll auch noch vors Release kommen.“, details base-chat rulings; DECISION_LOG 2026-12-05 "post-ad tasks before the ad" and "Coming soon Robux items before the release"; the old post-ad merge order: archive SCOPE; this item wins over "post-ad" or "no merge before Thu 2026-12-10" wording in plans and `docs/BACKLOG_LATER.md`). Rules: freeze Sun 2026-12-06 ~12:00 CET unchanged; each merge brings `main` into its branch, passes `lune run tools/check.luau` and its Studio test, then pushes to `main`; schema bumps strictly in turn, each with its save-migration test (V2-SPT and EVENTROBUX avoid a bump if they can; else they take the next number on `main` and the later branches renumber at their rebase); paid paths get receipt tests (idempotent, no grant lost, RECEIPTCAP pattern); product IDs come from the owner or the base chat verbatim, agents only enter them; a merge that breaks `main` is reverted by a new commit and the next one goes on; not merged by the freeze = next update (merges after the freeze wait for the RC10 publish; a hotfix during the ad is cut from the RC10 SHA if `main` already holds later merges). Order:
   - (0) the LAYOUT5/DECORPLACE A3 tap fix: done, merged to `main` 9893bbc (2026-12-05); Studio re-test PASS except the bar path lot to Place!.
   - (0b) **CM2-DECORPLACE-BARPATH** then **CM2-OFFERFIX** (tier S, entries below) · DONE 2026-12-05 (0d20a49, 16b47dd, Studio PASS) · no schema · no PC.
   - (1) **CM2-DECORECON-m, -b and -ID** · DONE 2026-12-05, merged to `main` (merge of `wip/CM2-DECORECON-b` @ 89e1fbc, Studio PASS) · formerly `wip/CM2-DECORECON-b` @ b077be8 (with the full-crate fix A2) · no schema bump · PC-50 done (models uploaded 2026-12-05; the reviewer commits the `.rbxm` and IDs on the branch), PC-44 (the 9 IDs) is the only blocker · step 51c plus 51, 91, 100.
   - (2) **CM2-V2-SPT with CM2-FIRSMALL-B** · `wip/CM2-FIRSMALL-B` @ d68bd33 (step 64); V2-SPT on `wip/CM2-V2-SPT` @ a048d2d (plan `docs/plans/CM2-V2-SPT.md`, headless 1616, IDs on the branch only), combined with `main` 350c2a2, FIRSMALL-B and EVENTROBUX on `wip/CM2-SPT-EVENT` for one Studio run (51, 51r, 51s, 52, 53, 64, 51e, 51c) · schema: none if possible · PC-42 done (models uploaded 2026-12-05; the reviewer commits them on the branch); waits on V2-SPT and the 2 product IDs; IDs of `TreeFrostcrown`/`TreeHollyberry` (149 R$) relayed by the owner or base chat once prices are confirmed.
   - (3) **CM2-EVENTROBUX** with **CM2-EVENTROBUX-m** · code `wip/CM2-EVENTROBUX` @ a11fa19 (merges V2-SPT a048d2d and DECORECON-b 58a5bc2; headless 1640/1640; IDs 0), models `wip/CM2-EVENTROBUX-m` @ 757a55e (9 event trees, source only) · schema: none if possible · PC-54 (upload of the 9 event trees) · Studio 51e, 51c, 51s, 52, 53 (queued) · IDs of the 3 event trees (199 R$) and `EventDecorPack` (29 R$) per the ruling below; the trees reach RC10 only if PC-54 is done and the owner confirms the event products before the freeze, else they stay "Coming soon" into the next update.
   - **Ruling for steps (2) and (3) (base chat 2026-12-05):** the product IDs of `TreeFrostcrown`/`TreeHollyberry` and of the 4 event products (`EventTreeCandlelight`, `EventTreeStarlight`, `EventTreeSnowberry`, `EventDecorPack`) reach `main` only after the owner confirms them directly in the dispatcher chat; an ID relayed any other way is not entered. Until then V2-SPT, FIRSMALL-B and EVENTROBUX may merge to `main` with those IDs left at 0: the products show "Coming soon", the code path ships and nothing is sold. Entering the confirmed IDs later is its own S update (as CM2-DECORECON-ID).
   - (4) **CM2-GAMEPAD** · `wip/CM2-GAMEPAD` (69169eb plus Amendment 2 bde1975; `main` cf7f9e3 merged in) · no schema · no PC · Amendment 2 Studio re-test PASSED 4/4 at bde1975; only the smoke run on the merged build is left.
   - (5) **CM2-G9d-b** · `wip/CM2-G9d-b` @ 0ed3fe0 · schema 31 · no PC · step 104 plus a full run.
   - (6) **CM2-32/33b** · `wip/CM2-32-33b` @ f2c10e4 (stacked on G9d-b) · schema 32 · no PC · step 105 plus a full run (one full run may cover (5) and (6) if they merge back to back).
   - (7) **CM2-REBIRTH** · `wip/CM2-REBIRTH` @ 68fd821 · schema 33 (29 → 31 → 32 → 33, rebase table in `docs/plans/CM2-REBIRTH.md` on the branch; DECORECON-b is then already on `main`, so its `Purchases.lua` row applies as written) · no PC · step 106 plus smoke and a full run.
   - (8) **CM2-SEASON2** last (visible only from 2026-12-26) · design `wip/CM2-SEASON2-D` @ 101ff40, code and models `wip/CM2-SEASON2` @ a52974a (contains D) · no schema (S4) · PC-51 (b1), PC-52 (b2), the SEASON2-m upload entry (filed when -m is green), PC-47 optional (c) · SEASON2-D/-a/-b1/-b2/-m/-c; Studio: SEASON2-a step 106 SEASON_FLIP is renumbered 108 at its merge (106 is REBIRTH's, 107 SEASON2-c's), plus a full run; the merge checks that the REBIRTH reset covers the winter goods stock.
   - (art) **CM2-BREAKART2** (not in the ruling's list; art only, no schema) · `wip/CM2-BREAKART2` (created by PC-41 step 2 from `main`; source on `main` aad3814) · PC-41 done (upload 2026-12-05; the reviewer commits the `.rbxm` and `upload` block on the branch); waits only on its merge step · L2 docs, L3 step 45; rides with any merge once L3 passes.
- **RC10 cut:** code freeze Sun 2026-12-06 about 12:00 CET; ONB6WIN must be in it; everything else done and green by then goes in, the rest (and the merge chain of item 3 not merged by then) ships in the next update; no Part placeholder live (NET1 only with the NET2 art, a decoration only with its model). The applied CM2-50a cut line and the dropped RC8/RC9: archive SLIM21.

**Ticked tasks:** archives SCOPE, SLIM22, SLIM21, SLIM19 (pointers). A newly ticked task adds its own `[x]` line under its section as before.

- [ ] **CM2-KID2b Server gate: supplier actions only at the lot computer** · L · Depends: KID2. Full entry: `docs/BACKLOG_LATER.md`.

- [ ] **CM2-RC10 Release before the ad** (owner 2026-12-02, DECISION_LOG "one release before the ad"; replaces CM2-RC9 and the RC8 publish; old RC9 text: `docs/archive/BACKLOG_DONE_2026-12-02_RC10PLAN.md`) · S (Studio runs and docs only) · Depends: CM2-ONB6WIN; time: starts at the code freeze Sun 2026-12-06 about 12:00 CET (hasseln stops picking then); whatever else is done and green on `main` goes in. Accept:
    - (a) On the cut SHA: standard checks, `lune run tools/check.luau`, `runPlaytest` full and soak PASS, `art.luau verify` 0 pending 0 failed, `git status --short src tests assets/art default.project.json` empty. A FAIL is fixed by about 16:00 CET or the failing task's commits are reverted by a new commit (never ONB6WIN, never a force-push), then the runs repeat.
    - (a1) PC-20 check (Studio, before B6b): after reopening the place, `ReplicatedStorage.ArtAssets` holds none of the CC0 templates named in `docs/plans/CM2-44.md` P1 (all Models ArtSource "blender"); if one is found, delete it and save the place (Ctrl+S, no publish).
    - (b) No Part placeholder live: NET1 only with the NET2 art; no decoration sold or placeable without its landed model.
    - (c) The planner files "PC-31 RC10 veröffentlichen" with the SHA and the steps of the dropped PC-30 (Studio restart, `git status` and docs-only diff check, B6b steps 1-4, Publish with "Restart servers for updates", version number; then, only if CM2-PRICES is in the cut, right after the publish: the owner sets the 7 Creator Hub prices (Monetization → Developer Products → product → price → Save): Cash Rush 9, Mountain Treasury 699, Village Vault 499, Cabin Chest 199, Sleigh Sack 79, Pinecone Purse 19, Tree Lot Starter Kit 49; Hot Cider Round stays 5; never before the publish, the live RC7 would show wrong prices; live check: shop cards and the purchase prompt of the Pinecone Purse both say 19), publish by about 17:00 CET, and the live checks: (1) "Being played by X – Join" teleports into that server (also from the "Join friend" pad; a slow teleport grants no own plot; "server full" shows an error); (2) two real clients: player 1 Saves → Duo → code, player 2 "Join friend" → keypad → lands on player 1's plot; (3) an account without a save plays after at most 2 taps; (6) icons and skins load (F9: no `[UiSkins] … failed`, or "all N skin pieces loaded" after "retrying in the background"); (6b) UI skins load (no flat look) on PC and phone in the live game; if they stay flat live: check F9 for `[UiSkins]`, wait for the background retry, rejoin, and re-run `lune run tools/ui/ui_assets.luau status`; still flat after that is a no-go item for the owner to decide (`ui_assets status` on 2026-12-04: 183 ok, 0 pending, 0 unresolved, 183 recorded, so the uploads are fine and the Studio timeouts are Studio-only; Studio logged `[UiSkins] 150 of 150 skin pieces failed after 3 attempts, flat look, retrying in the background: art_advent_backdrop=TimedOut, …` after step 19 on 2026-12-03; known in Studio since 2026-12-02); (8) the owner's real-phone check of the UI added after RC7 (about 10 min, phone in landscape; replaces the PC-14 emulator readings, owner 2026-12-03): HUD column and top bar (UIHALF, UICENTER, UIREF-HUD); PC menu tile and tutorial arrow (PCMENU); Lot Manager tabs, stacked details, recent order (LMSTYLE, LMFIX, UIREF-LM, LMb, LMc); placing bar at a bay with icons, plaque, garland and the Stock prompt (PLACEBAR, PLACEICONS, NOLAYOUT); Advent calendar tiles and art (ADVTILE, ADVART); plaques and the save panel (PLAQUE, SAVESTAT); plot pick on join (SPAWNb J7); status lines and the offer popup (KID3, KID3b, KID3c, OFFERPOP); Welcome back card (WBCARD), Advent centre reveal (ADVREVEAL), left HUD tile column (HUDTILE10); welcome gift toast, first-goals card, return welcome, square board and lot sign, ground trail (ONB6, ONB4, ONB5, ONB7, ONB3B); Decor panel, crate placement, cocoa machine (DECO1, DECO3, COCOA1); netting prompts, Netter card, Land card (NET1, NET3, NET4); break area, snowstorm, passers-by frame rate (BREAKART, STORM, PEDS); after the Hub price change the shop cards show 49/19/79/199/499/699/9 Robux (CM2-PRICES); the decor shop cells and the phone cells show the "+X% customers" badge without overlapping the Limited pill (CM2-DECORECON-a); then with Roblox language Deutsch: the UI stays English, supplier rows "HIGH DEMAND"/"LOW DEMAND", a long cart "+ N more" (CM2-43). overhead layout camera: real mouse click selects a decor, phone tap and drag, four lot corners in view (CM2-LAYOUTCAM step 5 and phone, BLOCKED in Studio 2026-12-03); The owner answers "RC10 Handy passt" or names what does not fit; on PASS the reviewer removes the "RC10 phone" parts from "Studio-Test ausstehend" and ticks 22 and 22a3; a FAIL becomes a hotfix task; new account: tutorial hint bar within 2 s of spawn and not covered by a delayed window for 20 s (CM2-SPAWNPOP step 5, BLOCKED in Studio 2026-12-03); (9) VIP purchase (only if CM2-VIPID is in the cut, else the VIP ships hidden): the owner pays 5 Robux once on the live game, the VIP drives up in the sports car, the prompt shows, the receipt grants, he buys one tree at 10x, a second receipt for the same purchase grants nothing; plus B6b step 6; optional (7): after 21:00 CET a new account gets the welcome gift once. Live check (8) also covers the residual list `docs/archive/BACKLOG_OPEN_2026-12-05_RC10LIVE.md` and the RC10 items of "Studio-Test ausstehend".
    - (d) RELEASE_CHECKLIST (the RC8 line replaced), the backlog header and "Für dich am PC" name the SHA; PROGRESS lists the tasks in it and those that ship after the ad.
    - (e) During the ad (to Thu 2026-12-10 08:59 CET) only hotfixes go live, no server restart without need.
    - (f) CM2-RECEIPTCAP (on `main` since 2026-12-05) ships roll-forward only: an older build clamps a boost over 21600 s on load, so never publish an older version over RC10; the publish uses "Restart servers for updates" so no old server keeps running.

- [ ] **CM2-BREAKART2 Fourth break-area seat** · MODEL · Depends: PC-41 (done 2026-12-05; merge chain "art", rides with any merge). Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-FIRSMALL-B Small and Medium models for the two special trees** · MODEL · Depends: CM2-FIRSMALL, V2-SPT (L2 only), PC-42 (done 2026-12-05); merge chain step 2. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-KITBALL `K.ball` docs match the kit** (planner 2026-12-05, CM2-DECORECON-m Amendment 2: `detail` 0 and 1 both give 20 triangles, the docs say 80) · S · Depends: CM2-DECORECON-m merged (post-ad). Change only text, never behaviour: the `ball` docstring in `tools/art/kit/cm2_kit.py` and the `K.ball` row in `.claude/skills/cm2-modeling/SKILL.md` say "detail 0 and 1 = 20 triangles, 2 = 80, 3 = 320". Accept: rebuilding DecorToyTrain and DecorWorkshopElf prints the committed `CM2_KIT_OK triangles=` values; `lune run tools/check.luau` PASS.

**Launch item 0d: vibe pass** (owner 2026-11-28 evening): done (VIBE1, VIBE2, VIBE2B–2D, VIBE3, VIBE3W, VIBE5, RAILSKIN, UISKIN, RC5FIX, HANG41, UIPOLISH, RC5, RC6; archive `docs/archive/BACKLOG_DONE_2026-11-29.md`), except:
- [ ] **CM2-VIBE4 Full UI redesign** · plans · Depends: UIP. Full entry: `docs/BACKLOG_LATER.md`.

- [x] **CM2-DECORPLACE-BARPATH Keep the last valid lot spot on a red hover** (follow-up of the CM2-DECORPLACE A3 Studio FAIL 2026-12-05; merge chain (0b), before GAMEPAD) · S · Depends: none (CM2-DECORPLACE and PLACEGHOST on `main`). Goal: moving the real mouse from a green lot spot to the Place! button must not end on a red spot. Do: in the placing hover (`src/client/DecorPlaceMode.lua`, `src/client/PlaceGhost.lua`) a hover over invalid (red or keep-clear) lot ground does not overwrite a held valid (green) spot; only a click moves the ghost to a red spot and shows its reason as before; a hover on valid ground still follows. Accept: headless row for the hover rule (valid then red hover keeps the valid spot; valid then valid moves; a click on red moves and shows the reason); `lune run tools/check.luau` PASS; Studio (render batch): the real mouse lot to Place! keeps green and Place! enabled, a real click on red still shows the reason. Studio may go to the queue.

- [x] **CM2-OFFERFIX Offer popup closes on a world click and is not clipped** (planner-high note from the CM2-LAYOUT5 A3 run 2026-12-05; merge chain (0b), before GAMEPAD) · S · Depends: none (CM2-OFFERPOP, CM2-LAYOUT5 on `main`). Goal: the offer popup no longer blocks the world and its "From the shop" row is fully visible. Do: `ModalCoordinator.outsideAction` returns `closeModal` when "Offer" is the held modal (the layout tiles stay hidden under it); `src/client/OfferPopup.client.lua` builds its window with `UiKit.window(panel, {garland = false})`. Accept: one test row in `tests/studio/Cases/ModalCoordinator_Test.lua` and the headless mirror (Offer held: outside click gives `closeModal`, a 12 px move gives none); `lune run tools/check.luau` PASS; Studio: show an offer, a world click hides it, screenshot of the From line unclipped. Studio may go to the queue.

- [ ] **CM2-DECORBADGE-ART Cut and show the owner's badge picture** (Danach of PC-46; optional; RC10 only if the picture and the upload land before the freeze) · S · Depends: PC-46, CM2-DECORBADGE. Goal: the badge plate shows the owner's picture. Do: (1) rename the owner's PNG to `assets/ui/raw/icon_sheet_14.png` (raw stays untracked), add a `SOURCES` row (1×1, `names = ["decor_badge"]`) and `LAYOUTS["decor_badge"] = ("slice", (600, 200), (100, 60, 500, 140))` in `tools/ui/cut_raw.py`, run it, commit the cut; the reviewer tells the chat „Batch 14 geschnitten“ with the upload command; (2) after the owner's upload `lune run tools/ui/ui_assets.luau generate` writes `art_decor_badge`; no code change (CM2-DECORBADGE picks the key). Accept: `ui_assets.luau check` ok, `lune run tools/check.luau` PASS; Studio desktop: shop and crate badges show the picture, text readable, no overlap with the Limited pill; phone in the RC10 phone check (8).

- [ ] **CM2-49T Record the owner's phone time for line 14** (Danach of PC-12; pick order: right after CM2-VIPID; RC10 scope, owner 2026-12-03 „tutorial soll noch in den release rein“) · S (docs only, no plan, no Studio run) · Depends: PC-12, CM2-TUT5 (done 2026-12-05, on `main`: PC-12's phone time now applies to the new TUT5 tutorial). Goal: the reviewer writes a PROGRESS.md entry "line 14 phone time (owner hand-test)" with the owner's time, device and remarks from the chat, and a status line under line 14. Accept: (a) the PC-16 pick is already in DECISION_LOG (2026-11-28); if the owner reports in chat that the game is published, the reviewer adds that date to that entry in the same commit; (b) time ≤ 3:00 → line 14 ticked and Gate A closed in the status header; time > 3:00 → line 14 stays open and the `planner` adds an M fix task right after line 14 (shorten the slowest step the owner names; delivery ETA and customer arrival values from `GameConfig` in the plan), placed at item 1 of the "1st Advent launch list", right after CM2-49T.
N6. **Launch order with art wiring.** After each launch-order task one art task whose Depends are met runs (MODEL rule 4). Gate C chain: all done except 21 CM2-G18 (readings), CM2-ARTREF (PC-1), 31 CM2-50, and 27b2 CM2-G9d-b and 27c CM2-32/33b (RC10 merge chain, Launch order item 3); then "After launch": 25a CM2-SPLIT-a → 25b → 25c → 22b CM2-UI-TPL (template repo only) → 32–37. Old chain verbatim: archive SLIM19.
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
27b2. [ ] **CM2-G9d-b Checkout stations 2 and 3** · L + MODEL · Depends: G9d-a, STAFF2. Full entry: `docs/BACKLOG_LATER.md`. wip: `wip/CM2-G9d-b` @ 0ed3fe0, schema 31, not merged (RC10 merge chain, Launch order item 3, step 5).
27c. [ ] **CM2-32/33b Free HQ move in layout mode** (OWNER DECIDED) · L (`planner-high`) · Depends: CM2-32/33a, CM2-G9c, CM2-G9d-b, CM2-STAFF2. Full entry: `docs/BACKLOG_LATER.md`. wip: `wip/CM2-32-33b` @ f2c10e4 (stacked on G9d-b), schema 32, not merged (RC10 merge chain, Launch order item 3, step 6).
27d. [ ] **CM2-32/33c Decorate inventory search, clear all and stock zones** · L · Depends: CM2-32/33a. Full entry: `docs/BACKLOG_LATER.md`.
31. [ ] **CM2-50 Final integration and regression** · S · Depends: everything done before. Accept: full Studio script PASS on the release commit, recorded in PROGRESS.md. **Status 2026-12-04 (latest, after CM2-BUS Amendment 1):** full run 110/111 at 89a8a04 (src and tests identical to 08b3e61; Studio a854a9ef, real Rojo sync, 2683 s); steps 101, 102, 103 PASS (bus fixed); only FAIL 37 NPC_WALK `visit:3 snapped 1 time(s): WalkingToCar@(15.1,32.7)->(17.0,33.0)`, solo 0/3 snaps (3 x `only {"37"}` 14/14), so the known flake CM2-NPCSNAP (`later`, not pulled before the freeze, owner ruling via the base chat); not ticked, CM2-RC10 repeats the full run on the release commit. Older statuses (2026-12-03: 108/108 at ab097a4 after CM2-50FIX; 100/108 at 4a0a558; 107/108 at 17c40bf): archive SLIM19.

**Owner decisions ~18:30 and ~19:10 (2026-12-04; DECISION_LOG "decor economy rework" and "cheaper Robux cash products"; PRICES and DECORECON-a in RC10 if done and green by the freeze, else the first post-ad update; never half-merged):**
- [x] **CM2-DECORECON-m Nine premium decor models** (done 2026-12-05: models f77fbcf, 4ce3120, b1af231, uploaded ed9841e; merged to `main` with the merge of `wip/CM2-DECORECON-b` @ 89e1fbc) · MODEL · Depends: PC-50 (done 2026-12-05; models built on `wip/CM2-DECORECON-b`); merge chain step 1. Full entry: `docs/BACKLOG_LATER.md`.
- [x] **CM2-DECORECON-b Robux decor half: 9 premium decorations** (done 2026-12-05: 977c72b, A2 b077be8, A3 89e1fbc; Studio PASS at 58a5bc2 and 89e1fbc; merged to `main`; the purchase dialog cancel needs a real click, in the RC10 live check (8)) · L · Depends: CM2-DECORECON-a, CM2-DECORECON-m; merge chain step 1; waits only on PC-44 (the 9 product IDs). Full entry: `docs/BACKLOG_LATER.md`.
- [x] **CM2-DECORECON-ID Enter the 9 premium decor product IDs** (done 2026-12-05: ac244ed, owner confirmed in the dispatcher chat, `GetProductInfo` of the 9 PASS; merged to `main`) · S · Depends: PC-44, CM2-DECORECON-b merged. Full entry: `docs/BACKLOG_LATER.md`.

**MODEL tasks** (rules, done list, CM2-ARTREF, CM2-44, owner requests 2026-11-26 incl. CM2-13D): full text in `docs/BACKLOG_LATER.md`.
- [ ] **CM2-ARTREF Look check of the modelled art against the reference screenshots** · MODEL · Depends: PC-1. Full entry: `docs/BACKLOG_LATER.md`.

**After launch**, unapproved owner ideas and the **Version 2 update**: full text in `docs/BACKLOG_LATER.md`.
32. [ ] **CM2-R4 Strict Luau types for all of `src/shared`** · S · Depends: the Roblox definitions file in CI. Full entry: `docs/BACKLOG_LATER.md`.
33. [ ] **CM2-GAMEPAD Gamepad support** (RC10 scope since owner 2026-12-05 ~10:45) · M · Depends: none. Full entry: `docs/BACKLOG_LATER.md`. wip: `wip/CM2-GAMEPAD` (69169eb plus Amendment 2 bde1975; `main` cf7f9e3 merged in), Amendment 2 re-test PASSED 4/4, smoke run open, not merged (RC10 merge chain, Launch order item 3, step 4).
33a. [ ] **CM2-GAMEPAD2 Gamepad cursor for layout mode** · M · Depends: CM2-GAMEPAD (merged). Full entry: `docs/BACKLOG_LATER.md`.
34–35, 37, 37c, 39, 40, 44. Dropped or moved (owner 2026-12-03, two DECISION_LOG entries; CM2-V2-PDC replaced by CM2-DECORECON-b): IDs and lines verbatim in archives SLIM19 and SLIM21.
36a. [ ] **CM2-G17a Season pass core: Stars, profile field, free-track claim** · L · Depends: CM2-G17, CM2-32/33b merged. Full entry: `docs/BACKLOG_LATER.md`.
36b. [ ] **CM2-G17b Season pass panel and rail button** · M · Depends: CM2-G17a. Full entry: `docs/BACKLOG_LATER.md`.
36c. [ ] **CM2-G17c "Snowfall Lantern" season decor model** · MODEL · Depends: CM2-G17. Full entry: `docs/BACKLOG_LATER.md`.
36d. [ ] **CM2-G17d Season pass premium track and Skip tier** · L · Depends: CM2-G17a, CM2-G17b, owner approval and product IDs. Full entry: `docs/BACKLOG_LATER.md`.
37a. [ ] **CM2-47D1 Confirm gamepass ownership before granting** · L · Depends: CM2-50. Full entry: `docs/BACKLOG_LATER.md`.
37b. [ ] **CM2-LOC13 Add the remaining Roblox auto-translation languages** · S · Depends: launch, B5.5. Full entry: `docs/BACKLOG_LATER.md`.
37d. [ ] **CM2-NPCSNAP Customer snaps at the queue corner** · L · Depends: CM2-RC4. Full entry: `docs/BACKLOG_LATER.md`.
38. [ ] **CM2-V2-SPT Robux special trees orderable** · L · Depends: CM2-SUP, CM2-G9d-a; RC10 merge chain step 2 with FIRSMALL-B (owner 2026-12-05 ~10:45 and ~11:15); Status 2026-12-05: `wip`, `wip/CM2-V2-SPT` @ a048d2d (plan `docs/plans/CM2-V2-SPT.md`, headless 1616, IDs on the branch only), being combined with `main` 350c2a2, FIRSMALL-B d68bd33 and EVENTROBUX on `wip/CM2-SPT-EVENT` for one Studio run (51, 51r, 51s, 52, 53, 64, 51e, 51c); IDs only after the owner confirms them in the dispatcher chat, merge with IDs 0 allowed (ruling in Launch order item 3). Full entry: `docs/BACKLOG_LATER.md`.
38a. [ ] **CM2-EVENTROBUX Event Robux items: 3 event trees and the event decor pack** (owner 2026-12-05 ~11:15, DECISION_LOG "Coming soon Robux items before the release"; RC10 merge chain step 3) · L (`planner-high`: Robux grant, receipts, save) · Status 2026-12-05: code committed on `wip/CM2-EVENTROBUX` @ a11fa19 (merges V2-SPT a048d2d and DECORECON-b 58a5bc2), headless 1640/1640, Studio 51e/51c/51s/52/53 queued, IDs 0 (ruling in Launch order item 3) · Depends: CM2-V2-SPT (reuse its species-unlock grant path where it fits), IDs relayed by the owner or base chat. Goal: `EventTreeCandlelight`, `EventTreeStarlight`, `EventTreeSnowberry` (199 R$) and `EventDecorPack` (29 R$, `ShopConfig` category Event, today `ready = false`, "Coming soon") become buyable. The planner decides with the least new system: what each grants (tree species unlock as V2-SPT, decor items for the pack), whether they sell only during their event (`EventConfig` Candlelight `robuxItems`) or always, models (MODEL sub-task, original) and strings. Accept: (a) a receipt grants exactly once (replay grants nothing more, no grant lost on a failed save; RECEIPTCAP pattern); (b) `ready = true` only with an ID in `CREATED_IDS`, else "Coming soon" stays; (c) headless tests for grant, replay, teammate save and sale; (d) no schema bump if avoidable, else the next number with a migration test; (e) Studio: buy in test mode, receive the item, rejoin keeps it.
38b. [ ] **CM2-EVENTROBUX-m Nine event tree models** (CandlelightFir, StarlightSpruce, SnowberryPine × Small/Medium/Large; built and committed 2026-12-05 on `wip/CM2-EVENTROBUX-m` @ 757a55e, source only in `assets/art/source/Trees/<Species>/<Size>/`) · MODEL · Depends: PC-54 (owner upload); merges with CM2-EVENTROBUX (merge chain step 3). Accept: the 9 `upload` blocks filled, `art.luau verify` 0 pending, 0 failed, asset IDs in `docs/MODEL_INTEGRATION.md`.
45. [ ] **CM2-V2-QSKIP Skip a quest for 5 Robux** · M (Robux) · Depends: CM2-G11. Full entry: archive.
46. [ ] **CM2-GROUPXFER Transfer the experience to the community NugatIndustries** · S · Depends: after the ad. Full entry: `docs/BACKLOG_LATER.md`.
47. [ ] **CM2-NOTIFY Send experience notifications** · L · Depends: PC-32, CM2-ONB5. Full entry: `docs/BACKLOG_LATER.md`.
48. [ ] **CM2-SEASON2-D Post-Christmas season design** · L · Depends: none (design written 2026-12-05 on `wip/CM2-SEASON2-D` @ 101ff40: `docs/plans/CM2-SEASON2.md`, no schema change); merge chain step 8. Full entry: `docs/BACKLOG_LATER.md`.
48a. [ ] **CM2-SEASON2-a Season switch and goods catalog core** · L · Depends: CM2-SEASON2-D; code on `wip/CM2-SEASON2`, merge chain step 8. Full entry: `docs/BACKLOG_LATER.md`.
48b. [ ] **CM2-SEASON2-b1 Winter goods models 1-8** · MODEL · Depends: CM2-SEASON2-D, PC-51 (upload; models on `wip/CM2-SEASON2`). Full entry: `docs/BACKLOG_LATER.md` on `wip/CM2-SEASON2`.
48b2. [ ] **CM2-SEASON2-b2 Winter goods models 9-16** · MODEL · Depends: CM2-SEASON2-D, PC-52 (upload; models on `wip/CM2-SEASON2`). Full entry: `docs/BACKLOG_LATER.md` on `wip/CM2-SEASON2`.
48m. [ ] **CM2-SEASON2-m Winter decor models** · MODEL · Depends: CM2-SEASON2-D; built on `wip/CM2-SEASON2`, files its upload PC entry when green. Full entry: `docs/BACKLOG_LATER.md` on `wip/CM2-SEASON2`.
48c. [ ] **CM2-SEASON2-c Winter decor, New Year events, radio and winter UI pictures** · M · Depends: CM2-SEASON2-a, -b1, -b2, -m; PC-47 optional (entry on `wip/CM2-SEASON2`). Full entry: `docs/BACKLOG_LATER.md` on `wip/CM2-SEASON2`.
49. [ ] **CM2-REBIRTH Rebirth: reset the market for a permanent cash bonus** · L · Depends: CM2-32/33b merged (rebase table in its plan); schema 33; merge chain step 7. Full entry: `docs/BACKLOG_LATER.md`.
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
