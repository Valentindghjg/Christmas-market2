# Claude Code — development backlog
Updated: 2026-12-04 (planner: owner feedback ~17:40 filed: CM2-NETSELF (L), CM2-ADVREVEAL (M), CM2-ANALYTICSBARS (S) after CM2-EVENTART, RC10 must-haves (owner ~17:50), Launch order item 1; before that planner: CM2-EVENTART and PC-43 filed (Batch 13 delivered); owner decision ~17:10 filed: CM2-SEASON2-D, -a, -b, -c, CM2-REBIRTH, CM2-DELIVERY, CM2-VISIT after RC10, Launch order items 1 and 3; before that planner: full backlog refresh after the hasseln run; CM2-SLIM run 18 moved done and queue text to `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`). Earlier updates of this line: git history of this file. Older done text: `docs/archive/BACKLOG_*.md`.
**hasseln picks from `docs/BACKLOG_INDEX.md`** and then reads only the chosen task's entry (`grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md`; a stub line here ending "Full entry: `docs/BACKLOG_LATER.md`" means the full entry is there). Index rule: "How to work".
Für dich am PC: **Open PC entries, in this order (section below):** PC-39 (VIP Guest product for 5 Robux; best before the freeze Sun 2026-12-06 12:00 CET, so CM2-VIPID puts the ID into RC10), PC-43 (upload of the 6 Batch-13 event pictures, as soon as the chat says „Batch 13 geschnitten“; before the freeze), PC-12 (tutorial time on the phone), PC-14 (tablet in the Studio emulator, during the run that picks CM2-UIP), PC-1 (reference screenshots), PC-29 (25 decorations; answer only if no), PC-32 (notification text and Open Cloud key); **after the RC10 publish (Sun 2026-12-06 ~17:00 CET):** PC-41 (BreakCampfire upload as version 3) and PC-42 (upload of the 4 special-tree models). PC-33 and PC-36 are done (Erledigt). **Release plan (owner 2026-12-02, DECISION_LOG "one release before the ad"): your ad runs Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET. One release, CM2-RC10, goes live before it: code freeze Sun 2026-12-06 about 12:00 CET, then the Studio full and soak run; you publish from the one Studio place by about 17:00 CET with "Restart servers for updates" (RELEASE_CHECKLIST B6b; never while an agent has uncommitted code: `git status --short src tests assets/art default.project.json` must be empty); RC10 files your PC entry (PC-31) with the SHA and the live checks.** What is not done and green at the freeze ships after the ad; during the ad only hotfixes. The four `wip/*` branches (GAMEPAD, G9d-b, 32/33b, FIRSMALL-B) stay off `main` until after the ad (Launch order item 3). Last full test of `main`: 110/111 at `89a8a04` (only the step 37 flake; never published). Your Hub steps (`docs/RELEASE_CHECKLIST.md` B7) and releases after RC10 (B6b, then CM2-LOC13): see there. Longer wording: `docs/archive/BACKLOG_DONE_2026-12-03_SLIM16.md`; this line verbatim: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`.
Status: **launched, public (16+) since 2026-11-29**: live version 320 = RC7 `8033c74` (place 92354134900807, universe 10777859950; DECISION_LOG 2026-11-29 "Released"); the duplicate universe 10779671861 is private. Every task lands on `main` as an update the owner publishes per RELEASE_CHECKLIST B6b. Binding order = "Launch order"; pick order = the index.
- Open in Gate A: only line 14 (phone time: PC-12 → CM2-49T). Open PC entries: the section below, in its order. Done PC entries: "Erledigt" below.
- Done except readings (not ticked): 22 CM2-43 (German locale → CM2-RC10 live check (8)); 22a3 (code done 2026-12-02 by CM2-UIHALF, which absorbed 22a3d CM2-UI3H; its phone readings → CM2-RC10 live check (8)); 22a and CM2-VIBE4 (by 22a4 CM2-UIP, now the tablet part only). 18a, 18a1, 18a4, 19 and 20 were ticked 2026-12-03 by the owner's real-phone reading of the live build RC7 (PROGRESS).
- **Release process (owner 2026-11-29):** exactly one Studio experience (place 92354134900807); the owner publishes it after the B6b checks; no release files, no `release.project.json` publish, no worktrees. Test code from `default.project.json` is inert live (code reading, DECISION_LOG 2026-11-29). While the owner runs B6b, agents leave the working tree alone (no checkout, reset or stash).
- **Next run** (planner refresh 2026-12-04): hasseln step 1 checks the open PC entries, then picks from `docs/BACKLOG_INDEX.md`: **CM2-EVENTART** first (cut now; wiring after PC-43), then **CM2-NETSELF**, **CM2-ADVREVEAL**, **CM2-ANALYTICSBARS** (owner feedback ~17:40; RC10 must-haves, owner ~17:50), then the PC follow-ups (CM2-VIPID, CM2-49T, CM2-UIP, CM2-ARTREF), then the readings rows and CM2-50; **at the code freeze Sun 2026-12-06 about 12:00 CET hasseln stops picking and runs CM2-RC10**. After the publish: CM2-BREAKART2 L1 (PC-41) and CM2-FIRSMALL-B L1 (PC-42) on their branches; then CM2-SEASON2-D and CM2-REBIRTH (owner 2026-12-04 ~17:10; design docs on `main`, code on `wip/CM2-SEASON2` and `wip/CM2-REBIRTH`); from Thu 2026-12-10 09:00 CET the post-ad merge order (Launch order item 3). A task not done and green by the freeze stays off `main` (`wip/<ID>`). Parallel code sessions: disjoint files and distinct schema numbers (next free 33). A task whose PC entry is open is skipped. Full text: archive SLIM16 and SLIM18.
- Owner decisions in force: reduced launch scope per Go/No-Go (2026-11-28); no Swarve pack in the game, it stays an optional template add-on 22b (2026-11-26); FPS measurements and captures gate no tick (2026-11-25).
- Hygiene: CM2-SLIM runs 13, 15 and 16 moved older done text and the entries of later tasks to `docs/archive/` and `docs/BACKLOG_LATER.md` (RC9 there means CM2-RC10; the stub Depends here win). GitHub issues stay open until the owner closes them.

## Für den Owner am PC
Blockers only the owner can resolve (Studio, Rojo plugin, access, tools, decisions). The `planner` writes them during `hasseln` in the format of `.claude/skills/hasseln/SKILL.md`; the next run checks each `Prüfen` first, then starts its `Danach` task.

### PC-39 Entwicklerprodukt „VIP Guest“ für 5 Robux anlegen (CM2-VIP)
- Status: offen
- Art: zugriff
- Problem: Der VIP-Gast (DECISION_LOG 2026-12-03 „a bus with passengers, VIP guest for 5 Robux“) braucht ein Entwicklerprodukt. Bezahlte Produkte legst nur du an und schaltest sie frei; die Agenten tun das nie. Ohne die ID bleibt der VIP im Spiel unsichtbar.
- Deine Schritte:
  1. create.roblox.com öffnen → Creator Hub → Creations → dein Erlebnis „Christmas Tree Village“.
  2. Links Monetization → Developer Products → „Create a Developer Product“.
  3. Name: `VIP Guest`; Beschreibung: `A rich guest buys one tree at 10x price.`; Preis: **5 Robux**; Bild optional (leer lassen geht). Speichern.
  4. In der Liste beim neuen Produkt die **Product ID** kopieren (lange Zahl).
  5. Im Chat schreiben: „PC-39: VIP Guest ID <Zahl>“.
- Prüfen: der Chat-Text enthält eine Zahl mit 9 bis 12 Ziffern; nach dem Einbau liefert `MarketplaceService:GetProductInfo(<ID>, Enum.InfoType.Product)` im Studio `PriceInRobux = 5` und `Name = "VIP Guest"`.
- Blockiert: CM2-VIPID und damit den Live-Teil von CM2-VIP (Code und Studio-Test laufen ohne ID; ohne ID bleibt der VIP verborgen)
- Danach: CM2-VIPID (die Zeile `VipGuest = <ID>,` in `CREATED_IDS` von `src/shared/ShopConfig.lua`, Studio-Smoke mit Schritt 53 und 102; vor dem Freeze, damit die ID in RC10 ist), dann der Live-Kauf-Check (9) in CM2-RC10 (du kaufst den VIP einmal für 5 Robux im Live-Spiel)
- WIP-Branch: none
- Seit: 2026-12-03, planner

### PC-43 Sechs Event-Bilder (Batch 13) hochladen (CM2-EVENTART)
- Status: offen (Schritt 1 erst, wenn der Chat „Batch 13 geschnitten“ meldet)
- Art: zugriff
- Problem: Dein Blatt `icon_sheet_13.png` (Batch 13 „Events“) liegt da; die Agenten schneiden es in 6 Bilder (CM2-EVENTART Schritt 1). Das Hochladen zu Roblox machst du (DECISION_LOG 2026-12-03 „art uploads run by the owner in batches“); erst danach können die Agenten die Bilder einbauen. Für RC10 bis Sa 2026-12-05 abends, spätestens vor dem Freeze So 2026-12-06 12:00 CET.
- Deine Schritte:
  1. Wenn der Chat „Batch 13 geschnitten“ meldet: PowerShell im Projektordner `C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market` öffnen; `ROBLOX_OPEN_CLOUD_API_KEY` und `CM2_ART_CREATOR` müssen gesetzt sein (wie bei PC-37); `lune` liegt in `%USERPROFILE%\.rokit\bin`.
  2. Diese Zeile einfügen und ausführen:
     `lune run tools/ui/ui_assets.luau upload; lune run tools/ui/ui_assets.luau status`
  3. **Nicht** `generate` ausführen; das machen die Agenten.
  4. Im Chat schreiben: „PC-43 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: in `assets/ui/uploads.json` haben alle 6 Stücke eine `imageId` (nicht null): `art_event_candlelight`, `art_event_frost`, `art_event_fair`, `art_event_christmaseve`, `art_community_boost`, `art_vip_guest`.
- Blockiert: CM2-EVENTART (Schritte 2 und 3)
- Danach: CM2-EVENTART Schritt (2) `generate`, dann (3) Einbau; in RC10, wenn bis zum Freeze fertig und grün, sonst nach der Werbung von `wip/CM2-EVENTART`
- WIP-Branch: none
- Seit: 2026-12-04, planner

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
- Danach: CM2-49T (docs only, braucht kein Studio; Pick-Reihenfolge direkt nach CM2-VIPID, vor dem Freeze)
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


#### Erledigt

- PC-33 to PC-40 (2026-12-03) are done: uploads and the group ID landed (CM2-OWNEDART, G9d-a, DECOPICS, BUSART, VIPCARART, COMMBOOST, PCSETICONS ticked); the full lines: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md` (section "PC Erledigt lines").
- PC-24, PC-28, PC-20 and PC-30 (2026-12-03 / 2026-12-02): text in `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`.

- PC-22, PC-27, PC-26, PC-25, PC-15, PC-23 (2026-12-02) and PC-21, PC-18, PC-19 (2026-12-01), PC-2 to PC-11, PC-13, PC-16, PC-17 (to 2026-11-28) are resolved or obsolete; their text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM15.md` (section "Erledigt"), `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md` and older archives.

## Studio-Test ausstehend
Queue of tasks whose Studio playtest is deferred to the next batch run (skill `cm2-task`, step 3). The reviewer adds entries and removes each one after its batch steps pass. "(PC-22)" marks desktop readings (viewport 1564x730, runnable); phone steps ("RC10 phone") go to the owner's real-phone check (8) of CM2-RC10 after the publish (owner 2026-12-03; the phone steps of UI already in the live RC7 passed by his reading, PROGRESS); G18 steps follow CM2-G18S. World screenshots stay BLOCKED (`screen_capture` renders the 3D world black); UI readings work. PASS evidence and the full intro: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`, `_SLIM14.md`, `_SLIM15.md` and PROGRESS.

- **Post-ad wip branches (not on `main`; run after RC10, in the merge order of Launch order item 3; each merge needs its Studio test before the push to `main`):** (1) **CM2-GAMEPAD** (`wip/CM2-GAMEPAD` @ 69722e3, plan `docs/plans/CM2-GAMEPAD.md` on the branch, headless 1528/1528): plan steps GP1-GP4 plus the check that the hint positions (they add `GetGuiInset()`) sit right; (2) **CM2-G9d-b** (`wip/CM2-G9d-b` @ 0ed3fe0, plan `docs/plans/CM2-G9d-b.md` with Amendment 1, headless 1548/1548, schema 31): step 104 CHECKOUT_STATIONS plus `runPlaytest {mode = "full"}` after the merge onto `main`; (3) **CM2-32/33b** (`wip/CM2-32-33b` @ f2c10e4, stacked on G9d-b, plan `docs/plans/CM2-32-33b.md` with Amendment 1, headless 1566/1566, schema 32): step 105 HQ_MOVE (needs 03 and 104) plus a full run after the G9d-b merge; (4) **CM2-BREAKART2** L3 step 45 and (5) **CM2-FIRSMALL-B** step 64 with CM2-V2-SPT, after their uploads (PC-41, PC-42).

- **CM2-FAVPROMPT and CM2-INVITE** (ticked 2026-12-03, no plan, client UI only; Studio 2026-12-03 steps 1-7 all BLOCKED: the test save is past goal 2, the Team panel is not reachable by hook, 780x281 needs window emulation) go to the CM2-RC10 live and phone checks (8) with a fresh account. Open: FAVPROMPT (1) one favorite prompt about 3 s after goal 2, none after goal 3, and during the tutorial it waits and fires once about 3 s after the tutorial ends; INVITE (4) "Invite friends" at the top row of the Team footer, (5) visible only when `SocialService:CanSendGameInviteAsync` is true, (6) tap opens the dialog, no error spam, (7) layout on desktop and 780x281 (member list >= 56 px, buttons >= 44 px, no overlap). Full wording: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`.
- **CM2-VIP residual** (ticked 2026-12-04, plan `docs/plans/CM2-VIP.md`, Studio PASS on real sync). Open, in the CM2-RC10 live check (8): (1) after PC-39 (reviewer commits `VipGuest = <id>` via CM2-VIPID) the owner pays 5 Robux once live: VIP drives up in the sports car, prompt, receipt grants, buys one tree at 10x, a repeated receipt grants nothing; (2) by eye: avatar, car and badge at the entrance. Until then the VIP stays hidden; fallback `GameConfig.VipGuest.Enabled = false`.
- **CM2-BUS residual** (ticked 2026-12-04, plan `docs/plans/CM2-BUS.md` with Amendment 1, Studio PASS: smoke 13/13, full `only {101,102,103}` 16/16). Open: (2) phone frame time with the bus in view and traffic on (CPU and GPU <= 33 ms, no stutter) in the CM2-RC10 live check (8); FAIL: hotfix `Traffic.Bus.Enabled = false`; (3) screenshots BLOCKED (`screen_capture` renders the 3D world black), look check by the owner.
- **CM2-TRAFFIC** (ticked 2026-12-03, 781fdde, Studio PASS, full run 2026-12-04 108/109 with step 37 flaky, see the watch item). Open: phone frame time (CPU and GPU <= 33 ms, camera down the road at the bridge 30 s, >= 3 cars) in the CM2-RC10 live check (8); FAIL: hotfix `Enabled = false`; screenshots BLOCKED, owner look check. Note: the smoke run took 384 s with step 101 (the 180 s cap covers the 13 smoke steps only).
- **Watch: step 37 NPC_WALK snap (flaky)**: full run 2026-12-04 and the CM2-50 full run (110/111 at 89a8a04) each snapped once in WalkingToCar@(~15,32.7)->(17.0,33.0), 0/3 solo reruns. Owner ruling: no fix before the freeze, CM2-NPCSNAP stays `later`, CM2-RC10 repeats the full run.
- **CM2-VIPLOOK residual** (ticked 2026-12-04, plan `docs/plans/CM2-VIPLOOK.md`, Studio PASS; front screenshot BLOCKED): in the CM2-RC10 live check (8) by eye: the VIP reads as rich (top hat, gold band, sunglasses, fur collar, long coat).
- **CM2-COMMBOOST residual** (ticked 2026-12-03, plan `docs/plans/CM2-COMMBOOST.md`, Studio PASS; BLOCKED: real rejoin, "Tutorial" state, 844x390): in the CM2-RC10 live and phone checks (8): (a) a real rejoin after a claim shows no pop-up; (b) with the tutorial active the pop-up stays hidden; (c) phone 844x390: no overlap, `TextFits` true; (d) the title is partly covered by the garland strip: offset it below the garland in `UiTheme.communityPopupLayout` or fix by eye; (e) a real group member claims live (GetGroupsAsync).
- **CM2-ADVNEW residual** (ticked 2026-12-03, plan `docs/plans/CM2-ADVNEW.md`, Studio PASS): in the CM2-RC10 live checks (8) by eye: an account that began on Dec 6 or later shows the earlier doors as plain closed doors (no grey tint, no "Missed"), Missed only from the first day on.
- **CM2-DECOPICS and CM2-OWNEDART residual** (ticked 2026-12-03, Studio batch PASS): in the CM2-RC10 live checks (8): (a) decor crate cells show the owner pictures and 0 `Viewport` on a save that owns decor; (b) an owned game pass shows `art_btn_owned`, "Owned", check badge, no ribbon (the hook `shopPasses` did not flip the card; likely a hook limitation); (c) phone 844x390: owned word fits, badge 20 px clear of the name, Cocoa "Yours!" green. Known console noise: 6x `rbxassetid://203785492 ... Asset type does not match`. A FAIL becomes a fix task.
- **CM2-SUPPROWS** (ticked 2026-12-03; desktop PASS at ab097a4): open, phone 844x390 (emulator, else CM2-RC10 phone check (8)): `Picture` 42, text 15, `TextFits` true, buttons >= 44 px, all text >= 12 px.
- **CM2-ADVRULES, CM2-ADVREVEAL, CM2-WBCARD, CM2-HUDTILE10 residual** (ticked 2026-12-03, Studio PASS at `49ed9e3`): in the CM2-RC10 live checks (8) by hand: (a) the grey tint of a Missed door reads clearly grey, no Limited tag on Market items; (b) ADVREVEAL phone 666x374: centre card inside the safe area, count-up and Limited pill readable, a tap closes it; (c) WBCARD phone: two-line card unclipped, height <= 200 px, button reachable; (d) HUDTILE10 phone: left tile column larger and clear of the top bar, pills and the Layout/Decorate tiles. Studio-only test save "Reveal Test" (id `4584569287_ae357a0eaa13adca`) remains; delete by hand when convenient.
- **CM2-41CASH NOTE path** (plan `docs/plans/CM2-41CASH.md`, ticked, Studio PASS): the `NOTE 41 cash outside the checkouts` line was never printed (no claimable reward in R2); see it in any later run where a quest is claimed; no dedicated run.
- **CM2-G9d-c and CM2-SPAWNPOP residual** (ticked 2026-12-03, Studio PASS; BLOCKED: tutorial hint on a new save): in the CM2-RC10 live checks (8): a new account shows the tutorial hint bar within 2 s of spawn and no delayed window covers it for 20 s. Known noise: `[ART] MissingArtAsset Trees/FrostcrownFir/Small`.
- **CM2-GOALPOP** (plan `docs/plans/CM2-GOALPOP.md` + Amendments, ticked; Studio 2026-12-03: steps 1-2 PASS after Amendment b): open plan Playtest steps 3-5 on desktop 1564x730 (3 rejoin: during the welcome toast `blockers.toast` true and `visible` false, afterwards `goalcard` `pop.key` `ladder:<step>` or `quest:<period>:<slot>`, `pop.remaining` > 0; 4 step 90 hold: `goalcard settle` keeps the ONB4 values; 5 fresh save: hint bar and arrow, card hidden, after the tutorial the card pops once and `questbadge` `shown` true; Quests opened/closed 20 times keeps one `AlertBadge`, badge inside the tile) and the phone 666x374 badge (>= 24 px at the tile corner, `probe ""` 0) in the RC10 phone check (8). Full wording: archive SLIM18.
- **CM2-35b** (plan `docs/plans/CM2-35b.md`, ticked; Studio step 1 and 3 PASS): open: step 2 (sell one tree, `analyticsdiff week` diffs 0 and soldToday +1; sale helpers are runner-internal, BLOCKED), the Analytics screenshot, phone 666x374 (range buttons >= 44, bars and rows inside the page) in the RC10 phone check (8).
- **CM2-LAYOUTCAM residual** (ticked 2026-12-03, Studio PASS; BLOCKED: real mouse click, phone; the desktop real-click part moves into CM2-LAYOUTFIX, which found the tile and picks not working with real input): in the CM2-RC10 live checks (8): overhead camera shows the whole lot, a real click selects decor, Place!/Cancel work, camera returns on exit; phone 666x374: tap selects, drag moves the ghost, all four lot corners in view.
- **CM2-LAYOUTFIX residual** (ticked 2026-12-04, Studio real-click PASS: tile, Done, decor click and drag, exits, smoke, 92c): open, in the CM2-RC10 live checks (8): phone 666x374 tap on the Layout tile, tap a decoration then drag, four lot corners in view; real click and drag on the Cocoa Machine, and a real click on a display tree or the netting machine selects nothing (plan Playtest steps 4-5, dropped by Amendment 3, code unchanged); after Done or a death the camera is the normal one (a Studio MCP tool artifact once left Scriptable, see plan Amendment 3).
- **CM2-NETANIM residual** (ticked 2026-12-03, Studio PASS; BLOCKED: M1/M2, phone frame time): in the CM2-RC10 live checks (8) by hand: M1 hold E 2 s at "Net tree!": a copy slides Mouth to Exit, bare before the net ring and netted after, carried tree hidden then back netted; M2 release E after about 1 s: copy vanishes, carried tree back bare; phone 666x374: electric and manual slides run without frame drops.
- **CM2-SHOPSCROLL** (plan `docs/plans/CM2-SHOPSCROLL.md` + Amendments 1 and 2, ticked; Studio 2026-12-03 R0-R4 PASS): open: plan step 6 phone 666x374 (buttons >= 44, one card row visible, touch-drag top to Coming soon, open/close 20 times keeps `Product_*`, `Header_*`, `Grid_*` counts stable), step 7 "Loading..." and Buy error status above `Header_Starter` with F9 clean, screenshots, SHOPART6 (d) pictures (Studio UiSkins 150/150 TimedOut is known; RC10 live check (6)). Full wording: archive SLIM18.
- **CM2-32/33a RC10 live** (ticked 2026-12-03, Studio PASS): by hand: Move ghost colours (green/red) and Place!; Move for the Cocoa Machine; a display tree and the netting machine are not selectable; L in stocking toggles the row and never opens layout mode (the layout L key is removed by CM2-LAYOUTFIX).
- **CM2-G9d-a residual** (ticked 2026-12-03, Studio PASS): not read, RC10 live: Land tab HQ 2 line "4 new tree species" without "(coming soon)", placement title "Placing White Pine" fits.
- **CM2-35c** (plan `docs/plans/CM2-35c.md`, ticked, Studio PASS): open: the Decorations block screenshot of the Analytics tab, in the CM2-RC10 checks. Fallback: `DecorAppeal.SightseersEnabled = false`.
- **CM2-TOASTFIT** (ticked 2026-12-03; Studio all BLOCKED, no toast trigger in Studio; stays queued): desktop 1564x730: (1) welcome, storm ("Snowstorm in 4s!") and error toasts as tall as their text (one line ~34 px, two ~52 px, >= 32 px), centred, slide plays, `probe ""` 0; (2) a two-line toast reaches 8 px below the 44 px toast row: only touches the hint bar or offer popup, no overlap; (3) skinned toast resizes with the toast; phone 666x374 in the RC10 phone check (8).
- **CM2-SHOPART6** (ticked 2026-12-03, Studio NOT run): run with CM2-SHOPSCROLL: every shop card and the Starter banner show their picture, the five cash packs visibly grow, F9 has no `[UiSkins] ... failed`, no cream-card halo at 2x.
- **CM2-PCSETICONS** (ticked 2026-12-03, Studio NOT run): desktop 1564x730: lot computer Settings menu shows five pictures (Saves, My team, Back, Find players, Sound), `probe ""` 0, Find players and Sound show the real gingerbread magnifier and gramophone after `generate`; phone in the RC10 phone check (8).
- **CM2-HQFX** (plan `docs/plans/CM2-HQFX.md`, ticked, Studio PASS): open: FPS on vs off over 10 s (limit drop <= 5 %; BLOCKED) and screenshots; the on-device look goes into the RC10 live/phone check (smoke above the chimneys of HQ 3 and 4, warm window glow, no stutter).
- **CM2-LMTABS** (plan `docs/plans/CM2-LMTABS.md`, ticked, Studio PASS): open: screenshots, 1920x1022 and phone 844x390 and 667x317 (tab column scrolls, Analytics visible when selected) in the RC10 phone check (8).
- **CM2-RADIO1** (plan `docs/plans/CM2-RADIO1.md` + Amendment 1, ticked, Studio PASS): "RC10 live" items: (1) by ear on a real device: each radio track 1-4 and the rotation audible at the music volume; (2) two clients: a visitor sees no radio prompt on a foreign plot and the owner's pick leaves the visitor's `musicstate` unchanged; (3) picker screenshots desktop and phone 844x390 and 667x317 (five buttons >= 44 px, `probe` 0). The owner's Studio save sits at radio Off (`MusicTrack` 0).
- **Older ticked tasks, open readings only** (all Studio PASS for the rest; screenshots BLOCKED because `screen_capture` renders the 3D world black; "RC10 phone" = phone check (8); full text of each: archive SLIM18):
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
  - **CM2-UIFIX1** (R3 rail centre PASS 2026-12-03): open, with every window closed `Hud.AbsolutePosition.Y + 58` is 20 +-4; on-screen gaps of `QuestPanel` (522,58,520,577, gaps 36/37) and `AdventPanel` (502,67,560,560, gaps 45/45), `probe ""` 0.
  - **CM2-STORM**: step 6 visual readings (1565x730, 1024x710, two clients), phones. **CM2-STORMWIND**: (b) `GetProductInfo` AssetTypeId 3 and `PreloadAsync` TimeLength 5-240 s for 97357579003831, else alternates 88733565266906, 116565742544806, else `WindSoundId = nil`; (c) `stormNow {mode="warning"}` then `IsPlaying`/`Looped` true after 6 s, `{mode="end"}` false within 6 s, then `{mode="auto"}`.
  - **CM2-ONB6**: plan Playtest step 3 on a phone (`welcomeGiftFirstJoin {at=1796587200}`, `welcomeGiftClear`, rejoin). **CM2-ONB3B**: Stock trail on the arriving bay (needs a hook), `SoundService.Effects.Cash` and first-sale sound, desktop screenshots, phone.
  - **CM2-SPAWNb**: J7 phone 666x374; `JoinSaveId`, `PlotPickSaveId`, teleport, two clients, "server full" via JoinFlow_Test + CM2-RC8. **CM2-KID3**: T4 phone; no hook reaches quest panel, event shop and shop error lines, stocking reason line, T2 no-trees half (needs `ui.forceStatus`, `stocking.forceReason`). **CM2-KID3b**: "Claim day N", phone. **CM2-KID3c**: team rows with a co-op save, `saveError*` lines, phone.
  - **CM2-PLAQUE**: `probe` with the plaque on finder, Music, Team, save picker, code pad, Stocking bar header, Break area header; 1920x1080, 1024x710, phone 666x374. **CM2-UIREF-LM, LMb, LMc**: phone readings, desktop `RecentOrder1` layout and states `noFreeBay`, `notEnoughBays`, `supplierOutOfStock`, `recommendNothing`, `recentOrderPreparing`. **CM2-UIREF-HUD**: (1) desktop geometry, (2) phone. **CM2-SAVESTAT**: save panel screenshots, `probe ""` 0, profile v2 from the DataStore.
  - **CM2-UIREF-ICONS, ICONSb, ICONS2, ICONS3**: per-plan art readings, screenshots, `probe ""` 0. **CM2-HQART1..4**: per tier road screenshot; steps 21, 58, 59, 66; **CM2-13D**: `Computer` <= 1.5 studs above the desk. **CM2-OFFERPOP**: O6 phone 666x374 (`probe "OfferUI"` 0, Close 44x44), O5 purchase dialog.
  - **CM2-VIBE1**: in a `rojo build` place: client Lighting at ClockTime 14 and 22, `NightLight`, snow rate 60, step 61, `Technology` Future; quality 1-3. **CM2-RC4 residual**: snow quality 1-3, ORD save switch. **CM2-UICLIP**: `probe` 0 on PlotPicker. **CM2-VIBE5 B1-B3**: road screenshot of green firs.
  - **CM2-TUTHOOK**: on a fresh save, `resetTutorial`, Supplier page, `AddRecommended` fills the cart, then the tutorial target moves to `OrderTrees`. **CM2-14W**: on all 6 plots truck cab toward the road and car nose into the lot (desktop).
  - **CM2-43** (22): Roblox language Deutsch: UI reads English, supplier rows "HIGH DEMAND"/"LOW DEMAND", cart over the preview limit "Your order: ..., + N more" -> CM2-RC10 live check (8) on the owner's phone; its PASS ticks 22. **CM2-UI1**: tablet -> UIP. **CM2-RAILSKIN**: Advent/Event rail label fit, 1024x710 `probe "HudRailUI"` 0 -> UIP tablet. **CM2-UIPOLISH**: with `DailyClaimable` or an advent card due, open and close a window: `MiniDaily`/`MiniAdvent` stay, no nil-call; Closed/Paused pill; 1024x710 `probe ""` 0 -> UIP tablet ("MemoryStoreService InternalError ... _Studio" is noise).
- **CM2-G18** (plan `docs/plans/CM2-G18.md`, code committed, NOT ticked; `SoundIds` shipped by CM2-G18S; Studio 2026-12-03 steps 0-4, 6a, 6b PASS; step 8 satisfied by the full run of 2026-12-04): open: step 5 (real rejoin through the DataStore, BLOCKED) and 6c (owner presses a button and hears the click; drops a carried tree onto the wrong car and hears the Error toast, Amendment 1) in the CM2-RC10 live check (8). G18 ticks when steps 5 and 6c have passed; then remove this entry.

## How to work
- Pick the next task from `docs/BACKLOG_INDEX.md` (column `#` = pick order) and read only its entry here (grep by ID). Work in dependency order ("Rules for the order"); a task ends with implementation, tests, a PROGRESS entry, the commit SHA and reviewer evidence, never on code generation alone.
- **Index rule (CM2-BLIDX):** every agent that ticks a task, files one, or changes its status, depends or PC entry updates the task's row in `docs/BACKLOG_INDEX.md` in the same commit (a ticked task's row is removed, the rows after it are renumbered); a change to "Studio-Test ausstehend" also updates the index queue line. The reviewer checks it before committing. Each open task has exactly one open-checkbox entry here and one index row.
- CM2-01..CM2-50 are **planning IDs**; `(#n)` is the GitHub issue `https://github.com/Valentindghjg/Christmas-market2/issues/n` (CM2-01..19 → #1–#19, CM2-20..50 → #21–#51; the P0–P5 mapping: `docs/archive/BACKLOG_DONE_2026-11-29.md`). The owner closes an issue when the line that covers it is done. Publication and paid actions require explicit owner approval.
- Old follow-up IDs (2026-11-21 review) and the lines that cover them: CM2-R2 → closes with CM2-44; R4 → 32; G8 → 26; G9 → 27a, 27b; G13 → 27; G17 → 36; G18 → 21.
- **Repo hygiene:** `.claude/settings.local.json` exists, is not git-ignored and must never be committed; stage files by name, never `git add -A` or `git add .`.

## Recurring task: CM2-SLIM repo hygiene (owner decision 2026-11-24)
One `cm2-task` per run, ID `CM2-SLIM` plus its date. **Tier S**: no planner; `implementer` (Sonnet medium) works from the plan below; `reviewer` puts `(CM2-SLIM)` in every commit subject (the due check finds the last run by it).

**Due** (hasseln step 2 checks it before picking a task; by hand: `cm2-task CM2-SLIM`) when any holds: no commit subject has `CM2-SLIM` yet; 8 or more `feat`/`fix` commits since the last one (`git log --oneline <last SLIM sha>..HEAD | grep -cE "^[0-9a-f]+ (feat|fix)"`); `docs/CLAUDE_BACKLOG.md` or `docs/DECISION_LOG.md` over 80 KB, or `CLAUDE.md` over 16 KB; the next task is CM2-47 (QA) or CM2-48 (release candidate); or the open tasks and the index rows differ in number (`grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md` vs `grep -cE '^\| [0-9]+ \|' docs/BACKLOG_INDEX.md`; that run rebuilds the index rows from the backlog entries).

**Plan:** Goal, Method, Find, Fix, File-do-not-fix and Accept stand unchanged in the standing plan `docs/plans/CM2-SLIM.md` (tier S; moved by CM2-SLIM4b); each run passes that path to `implementer`. Open entries of tasks filed to start after CM2-RC9 (now CM2-RC10) live in `docs/BACKLOG_LATER.md` (run 13; stubs stay here); the method for it: the plan's Amendment 1.

Runs: 15 runs 2026-11-25 to 2026-12-02 (find them by `git log --grep CM2-SLIM`; run 7 was inside CM2-CLEAN1); 2026-12-03 (runs 16 and 17, commits tagged CM2-SLIM; archives `docs/archive/BACKLOG_DONE_2026-12-03_SLIM16.md`, `_SLIM17.md`). Follow-ups CM2-SLIM1..10 and SLIM4b are done (archives); the splits 25a–25c come after launch.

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
0e-0i. **Done items 0e (cleanup, onboarding), 0f (kid-simple UI), 0g (netting machine), 0h (decorations, hot chocolate machine), 0i (HQ art upgrade)**: all on `main` and shipping in CM2-RC10; their orders and rules verbatim: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md` (section "Launch items 0e-0i"). Kid-simple UI rules 1-7: PRODUCT_SPEC top bullet "Kid-simple UI".
1. **Pick order to the freeze** (planner refresh 2026-12-04, after the hasseln run; owner 2026-12-02 "one release before the ad"): items 0e-0i and 1a-1f are done (their Studio residuals sit in "Studio-Test ausstehend" and the CM2-RC10 live checks). Assuming the owner resolves the open PC entries before the next run, their follow-ups go first: **CM2-VIPID** (PC-39; before the freeze so the VIP ID is in RC10) → **CM2-49T** (PC-12; a time > 3:00 files an M fix task right after line 14) → **22a4 CM2-UIP** (PC-14, owner at the PC; ticks 22a and CM2-VIBE4 with the RC10 phone check) → **CM2-ARTREF** (PC-1; a deviation becomes a MODEL rework with an owner upload after the freeze) → readings rows (G18, 49, 43, UI3, UI, VIBE4: ticked by their readings, no pick); CM2-LAYOUTFIX done 2026-12-04; **CM2-EVENTART** (Batch 13 delivered 2026-12-04, M, client UI art with today's look as fallback; DECISION_LOG "post-Christmas season, rebirth …", last bullet) is picked first: step 1 cut now, steps 2-3 after PC-43; not done and green by the freeze, it ships after the ad from `wip/CM2-EVENTART`; right after it the owner feedback ~17:40 (DECISION_LOG "Advent reveal and Analytics chart look bad …"): **CM2-NETSELF** (L, Studio now) → **CM2-ADVREVEAL** (M) → **CM2-ANALYTICSBARS** (S), RC10 must-haves (owner ~17:50 „soll auch noch vor Release rein“); one not green at the freeze: hasseln tells the base chat, it ships with its switch or fallback off → **CM2-50** (status 110/111 at 89a8a04, only the step 37 flake) → **CM2-RC10** at the freeze (Sun 2026-12-06 about 12:00 CET; it repeats the full run on the cut SHA). Any M fix task filed for a FAIL goes right after the failing line. The friends test (line 15) stays optional. After the publish (from ~17:00 CET): PC-41 → CM2-BREAKART2 L1 and PC-42 → CM2-FIRSMALL-B L1, each on its wip branch, nothing merged.
1a-1f. **Owner-feedback batches of 2026-12-03** (RC10 owner feedback, Advent and welcome-card wishes, "Owned" picture and supplier rows, favorite/invite/Advent for new players/community boost, customer cars, bus and VIP guest): all done except CM2-VIPID (item 1) and CM2-49T; their Studio residuals sit in "Studio-Test ausstehend". Lane notes, freeze-risk rules and orders verbatim: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md` (section "Launch order items 1a-1f"). Not green by Sat 2026-12-05 12:00 CET: TRAFFIC ships with `Traffic.Enabled = false`, BUS and VIP with `Traffic.Bus.Enabled` / `VipGuest.Enabled` off.
2. Then **Gate C** (N6), from 21 CM2-G18 (ticked by 21b CM2-G18S under item 1); the RC8 hold on CM2-35a is lifted (2026-12-02). Owner 2026-12-02: the whole December scope (Gate C through CM2-50; rows `later` and `owner` excluded) is the target for CM2-RC10 on Sun 2026-12-06; what misses the freeze ships after the ad. CM2-45c (3rd Advent, live from 2026-12-13 00:00 UTC): in RC10 if done, else in the first update after the ad (from Thu 2026-12-10 09:00 CET).
3. **Post-ad merge order** (planner 2026-12-04; owner rule: no wip merge into `main` before RC10; starts Thu 2026-12-10 09:00 CET, when the ad ends; each merge needs its Studio test before it is pushed to `main`; hotfixes during the ad go first): (1) **CM2-GAMEPAD** (`wip/CM2-GAMEPAD` @ 69722e3; Studio GP1-GP4) → (2) **CM2-G9d-b** (`wip/CM2-G9d-b` @ 0ed3fe0, schema 31; Studio step 104, then a full run) → (3) **CM2-32/33b** (`wip/CM2-32-33b` @ f2c10e4, stacked on G9d-b, schema 32; Studio step 105, then a full run) → (4) **CM2-SEASON2** (`wip/CM2-SEASON2`; owner 2026-12-04 ~17:10, top post-ad priority: SEASON2-D design docs on `main` from the RC10 publish, a-c code on the branch from `main`, files disjoint from the chain above where possible, schema 33 only if SEASON2-D needs it; Studio per its plans plus a full run; target published by Sun 2026-12-20, flips by itself 2026-12-26 00:00 UTC) → (5) **CM2-FIRSMALL-B** together with **CM2-V2-SPT** (`wip/CM2-FIRSMALL-B` @ 1cf3b83 after PC-42; step 64 PASS) → (6) **CM2-BREAKART2** (`wip/CM2-BREAKART2` after PC-41; L2 docs, L3 step 45; art only, may go earlier with any merge once its Studio step passes) → (7) **CM2-REBIRTH** (`wip/CM2-REBIRTH` from `main`, schema 34, or 33 if SEASON2 takes none; Studio per its plan plus a full run). Then the `later` rows in index order (CM2-DELIVERY and CM2-VISIT first, owner order); CM2-G17a-d only when the owner schedules the season pass.
- **Cut line (applied):** CM2-50a listed CM2-49T, CM2-SUPP, CM2-UI3H and CM2-UIP as "out of 1st Advent launch"; they come as post-launch updates. RC8 (tested cut `0d9c006`) and RC9 are dropped (owner 2026-12-02). **RC10 cut:** code freeze Sun 2026-12-06 about 12:00 CET; ONB6WIN must be in it; everything else done and green by then goes in, the rest ships after the ad (from Thu 2026-12-10 09:00 CET); no Part placeholder live (NET1 only with the NET2 art, a decoration only with its model).

- [x] Item 0f done, one line each in `docs/archive/BACKLOG_DONE_2026-12-02_SLIM14.md`: CM2-KID1, CM2-KID2, CM2-KID3, CM2-KID3b, CM2-KID3c, CM2-OFFERPOP (2026-11-30 to 2026-12-01).
- [ ] **CM2-KID2b Server gate: supplier actions only at the lot computer** · L · Depends: KID2. Full entry: `docs/BACKLOG_LATER.md`.
- [x] Item 0f done, one line each in the archive SLIM14: CM2-SPAWNa, CM2-SPAWNb, CM2-SPAWNbF, CM2-SPAWNbT, CM2-SPAWNc, CM2-PLAQUE, CM2-UIREF-LM, CM2-UIREF-LMb, CM2-UIOPEN, CM2-UIREF-LMc (2026-12-01).
- [x] CM2-LMTABS Catalog and Analytics tiles in the Lot Manager, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
- [x] CM2-41CASH Step 41 cash check narrowed to a snapshot, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] Item 0f done, one line each in the archive SLIM14: CM2-UIREF-HUD, CM2-SAVESTAT, CM2-UIREF-ICONS, ICONSb, ICONS2, ICONS3, CM2-PRICEFIT, CM2-KID2a, CM2-BROWSE (2026-12-02).

**Launch item 0e: cleanup, then first-session onboarding** (owner 2026-11-29): done; intro verbatim in `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`.
- [x] Item 0e done, one line each in the archive SLIM14: CM2-CLEAN1, CM2-CLEAN2, CM2-BLIDX, CM2-CHECK, CM2-ONB1, CM2-ONB2 (2026-11-29 to 2026-11-30).
- [x] Item 0e done, one line each in `docs/archive/BACKLOG_DONE_2026-12-02_PLAN15.md` (with the LMSTYLE rules): CM2-ONB3, ONB3B, UIHALF, PLACEBAR, ONB6, STORM, UICENTER, UIFIX1, LMFIX, NOLAYOUT, PCMENU, LMSTYLE-0, -a, -b, -c (2026-12-02; LMSTYLE-c `9bb8bd6`, ticked by the planner 2026-12-02 from the reviewer's record).
- [x] CM2-RC8FIX1 done 2026-12-02 (code `55e2dab`), text in `docs/archive/BACKLOG_DONE_2026-12-02_RC8FIX1-SKINRETRY.md`.
- [x] CM2-RC8 Release candidate before the ad, done 2026-12-02, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-SKINRETRY done 2026-12-02 (code `8de4f4a`; background retry verified in the RC8 release check: 136/136 ready, round 9), text in `docs/archive/BACKLOG_DONE_2026-12-02_RC8FIX1-SKINRETRY.md`.
- [x] CM2-ONB6WIN, PLACEICONS, ADVTILE, ADVART, ONB4, ONB5, ONB7 done 2026-12-02/03, entries verbatim in `docs/archive/BACKLOG_DONE_2026-12-03_LAYOUT.md`.
- [x] CM2-STORMWIND Wind loop for the snowstorm, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
- [x] CM2-BREAKART done 2026-12-02, line in `docs/archive/BACKLOG_DONE_2026-12-02_PLAN15.md`.

**Launch item 0g: tree netting machine** (owner 2026-11-30): done; intro verbatim in `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`.
- [x] CM2-NET1 Manual netting machine and the net-before-car flow, done 2026-12-02, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-NET2 Netting machine models, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-NET3 Netter employee, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-NET4 Electric netting machine at HQ 2, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-PEDS Passers-by, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-NET4FIX Electric netting advances on its own, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-LAYOUTFIX Layout tile by real click, camera returns, L key removed, done 2026-12-04 (plan `docs/plans/CM2-LAYOUTFIX.md` with Amendments 1-3; F3 and F5 dropped; Studio real-click PASS, see PROGRESS)
- [ ] **CM2-RC10 Release before the ad** (owner 2026-12-02, DECISION_LOG "one release before the ad"; replaces CM2-RC9 and the RC8 publish; old RC9 text: `docs/archive/BACKLOG_DONE_2026-12-02_RC10PLAN.md`) · S (Studio runs and docs only) · Depends: CM2-ONB6WIN; time: starts at the code freeze Sun 2026-12-06 about 12:00 CET (hasseln stops picking then); whatever else is done and green on `main` goes in. Accept:
    - (a) On the cut SHA: standard checks, `lune run tools/check.luau`, `runPlaytest` full and soak PASS, `art.luau verify` 0 pending 0 failed, `git status --short src tests assets/art default.project.json` empty. A FAIL is fixed by about 16:00 CET or the failing task's commits are reverted by a new commit (never ONB6WIN, never a force-push), then the runs repeat.
    - (a1) PC-20 check (Studio, before B6b): after reopening the place, `ReplicatedStorage.ArtAssets` holds none of the CC0 templates named in `docs/plans/CM2-44.md` P1 (all Models ArtSource "blender"); if one is found, delete it and save the place (Ctrl+S, no publish).
    - (b) No Part placeholder live: NET1 only with the NET2 art; no decoration sold or placeable without its landed model.
    - (c) The planner files "PC-31 RC10 veröffentlichen" with the SHA and the steps of the dropped PC-30 (Studio restart, `git status` and docs-only diff check, B6b steps 1-4, Publish with "Restart servers for updates", version number), publish by about 17:00 CET, and the live checks: (1) "Being played by X – Join" teleports into that server (also from the "Join friend" pad; a slow teleport grants no own plot; "server full" shows an error); (2) two real clients: player 1 Saves → Duo → code, player 2 "Join friend" → keypad → lands on player 1's plot; (3) an account without a save plays after at most 2 taps; (6) icons and skins load (F9: no `[UiSkins] … failed`, or "all N skin pieces loaded" after "retrying in the background"); (6b) UI skins load (no flat look) on PC and phone in the live game; if they stay flat live: check F9 for `[UiSkins]`, wait for the background retry, rejoin, and re-run `lune run tools/ui/ui_assets.luau status`; still flat after that is a no-go item for the owner to decide (`ui_assets status` on 2026-12-04: 183 ok, 0 pending, 0 unresolved, 183 recorded, so the uploads are fine and the Studio timeouts are Studio-only; Studio logged `[UiSkins] 150 of 150 skin pieces failed after 3 attempts, flat look, retrying in the background: art_advent_backdrop=TimedOut, …` after step 19 on 2026-12-03; known in Studio since 2026-12-02); (8) the owner's real-phone check of the UI added after RC7 (about 10 min, phone in landscape; replaces the PC-14 emulator readings, owner 2026-12-03): HUD column and top bar (UIHALF, UICENTER, UIREF-HUD); PC menu tile and tutorial arrow (PCMENU); Lot Manager tabs, stacked details, recent order (LMSTYLE, LMFIX, UIREF-LM, LMb, LMc); placing bar at a bay with icons, plaque, garland and the Stock prompt (PLACEBAR, PLACEICONS, NOLAYOUT); Advent calendar tiles and art (ADVTILE, ADVART); plaques and the save panel (PLAQUE, SAVESTAT); plot pick on join (SPAWNb J7); status lines and the offer popup (KID3, KID3b, KID3c, OFFERPOP); Welcome back card (WBCARD), Advent centre reveal (ADVREVEAL), left HUD tile column (HUDTILE10); welcome gift toast, first-goals card, return welcome, square board and lot sign, ground trail (ONB6, ONB4, ONB5, ONB7, ONB3B); Decor panel, crate placement, cocoa machine (DECO1, DECO3, COCOA1); netting prompts, Netter card, Land card (NET1, NET3, NET4); break area, snowstorm, passers-by frame rate (BREAKART, STORM, PEDS); then with Roblox language Deutsch: the UI stays English, supplier rows "HIGH DEMAND"/"LOW DEMAND", a long cart "+ N more" (CM2-43). overhead layout camera: real mouse click selects a decor, phone tap and drag, four lot corners in view (CM2-LAYOUTCAM step 5 and phone, BLOCKED in Studio 2026-12-03); The owner answers "RC10 Handy passt" or names what does not fit; on PASS the reviewer removes the "RC10 phone" parts from "Studio-Test ausstehend" and ticks 22 and 22a3; a FAIL becomes a hotfix task; new account: tutorial hint bar within 2 s of spawn and not covered by a delayed window for 20 s (CM2-SPAWNPOP step 5, BLOCKED in Studio 2026-12-03); (9) VIP purchase (only if CM2-VIPID is in the cut, else the VIP ships hidden): the owner pays 5 Robux once on the live game, the VIP drives up in the sports car, the prompt shows, the receipt grants, he buys one tree at 10x, a second receipt for the same purchase grants nothing; plus B6b step 6; optional (7): after 21:00 CET a new account gets the welcome gift once.
    - (d) RELEASE_CHECKLIST (the RC8 line replaced), the backlog header and "Für dich am PC" name the SHA; PROGRESS lists the tasks in it and those that ship after the ad.
    - (e) During the ad (to Thu 2026-12-10 08:59 CET) only hotfixes go live, no server restart without need.

- [ ] **CM2-BREAKART2 Fourth break-area seat** · MODEL · Depends: PC-41 (after the RC10 publish). Full entry: `docs/BACKLOG_LATER.md`.
- [x] CM2-FIRSMALL The `Trees/FrostcrownFir/Small` console line, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [ ] **CM2-FIRSMALL-B Small and Medium models for the two special trees** · MODEL · Depends: CM2-FIRSMALL, V2-SPT (L2 only), PC-42. Full entry: `docs/BACKLOG_LATER.md`.
**Launch item 0h: 20 decorations and the hot chocolate machine**: order in 0h above; intro and full entries in `docs/BACKLOG_LATER.md` (CM2-SLIM run 13, 2026-12-02; owner 2026-12-02: DECO1 and DECO3 now come before the RC10 freeze; the stub Depends here win).
- [x] CM2-DECO1 Cash decor shop and purchase, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-DECO3 Place decor from the crate, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
- [x] CM2-DECO2a/2b/2c Models for the 9 new decorations, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-COCOA1 Hot chocolate vending machine, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
- [x] CM2-DECO2d Hot chocolate vending machine model, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-DECO4a/4b Models for the 11 existing decorations, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-DECO4c Models for the 5 Frost decorations, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_SLIM17.md`
- [x] CM2-RADIO1 HQ radio picks the music, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_LAYOUT.md`
- [x] CM2-RADIO2 Radio and shelf model, done merged 2026-12-01, see `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`

**Launch item 0i: HQ art upgrade** (owner 2026-12-01): HQART0–4 done; the common HQART rules and Accept: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`. Open: none (CM2-HQFX done 2026-12-03).
- [x] Item 0i done, one line each in the archive SLIM14: CM2-HQART0, HQART4, HQART3, HQART2, HQART1 (2026-12-01), CM2-KAWN.
- [x] CM2-HQFX Chimney smoke and warm interior light, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-03_LAYOUT.md`

**Launch item 0d: vibe pass** (owner 2026-11-28 evening): done (VIBE1, VIBE2, VIBE2B–2D, VIBE3, VIBE3W, VIBE5, RAILSKIN, UISKIN, RC5FIX, HANG41, UIPOLISH, RC5, RC6; archive `docs/archive/BACKLOG_DONE_2026-11-29.md`), except:
- [ ] **CM2-VIBE4 Full UI redesign** · plans · Depends: UIP. Full entry: `docs/BACKLOG_LATER.md`.

- [ ] **CM2-49T Record the owner's phone time for line 14** (Danach of PC-12; pick order: right after CM2-VIPID; RC10 scope, owner 2026-12-03 „tutorial soll noch in den release rein“) · S (docs only, no plan, no Studio run) · Depends: PC-12. Goal: the reviewer writes a PROGRESS.md entry "line 14 phone time (owner hand-test)" with the owner's time, device and remarks from the chat, and a status line under line 14. Accept: (a) the PC-16 pick is already in DECISION_LOG (2026-11-28); if the owner reports in chat that the game is published, the reviewer adds that date to that entry in the same commit; (b) time ≤ 3:00 → line 14 ticked and Gate A closed in the status header; time > 3:00 → line 14 stays open and the `planner` adds an M fix task right after line 14 (shorten the slowest step the owner names; delivery ETA and customer arrival values from `GameConfig` in the plan), placed at item 1 of the "1st Advent launch list", right after CM2-49T.
N6. **Launch order with art wiring.** After each launch-order task one art task whose Depends are met runs (MODEL rule 4); the "1st Advent launch list" above sets the Gate B order (done steps and the old chain: archive).
   - Gate C (after item 1; target: in CM2-RC10, freeze Sun 2026-12-06 about 12:00 CET): deferred launch items first (CM2-BLIDX and CM2-CHECK moved to 0e by the owner 2026-11-29): 21 **CM2-G18** (ticked by 21b **CM2-G18S**, pulled forward to item 1) → **CM2-44** (PC-20 during its run) → **CM2-ARTREF** (21a CM2-UISCAN and CM2-13D are done); then 26a **CM2-35a** → 26b **CM2-35b** → 26c **CM2-35c** → 27 **CM2-32/33a** (lane 2, before G9c) → 27a **CM2-G9c** → 27b **CM2-G9d-a** (+ part M) → 27b3 **CM2-G9d-c** (RC10, owner 2026-12-03) → 27b2 **CM2-G9d-b** (after the ad) → 27c **CM2-32/33b** (freeze risk high; expected after the ad) → 28 **CM2-45b** → 29 **CM2-28** → 30 **CM2-45c** → 31 **CM2-50**; then "After launch": 25a **CM2-SPLIT-a** → 25b → 25c → 22b **CM2-UI-TPL** (template repo only) → 32–37.
   - CM2-SLIM before CM2-47 and CM2-48 (due rule) and whenever its due rule fires.
N7. **Owner actions outside a task**: the friends test (line 15, `docs/archive/FRIENDS_TEST.md`), unblocked since N3b passed; the Roblox group ID for line 18 (optional, the bonus stays hidden while it is 0); liked/disliked UI screenshots for line 22a (optional; CM2-UI needs no image uploads since 2026-11-26).

**Gate A — core loop and friends test (target 2026-11-26)**
1–13d, 14a, 15. [x] Done 2026-11-22 to 2026-11-26 (list and full lines: `docs/archive/BACKLOG_DONE_2026-11-29.md` and older archives).
   - Probe scope (planner decision 2026-11-25, standing): H4 runs skip the Roblox `TouchGui` and judge the rail overlap rule on its shown buttons, not the transparent `Rail` ScrollingFrame box; a real button overlap stays a violation.
14. [ ] **CM2-49 Short guided tutorial** (RC10 scope, owner 2026-12-03; tutorial not delayed by CM2-SPAWNPOP) · M · Depends: CM2-N2, CM2-40. Full entry: `docs/BACKLOG_LATER.md`.

**Gate B — Go/No-Go build (2026-11-28)**
16–18, 18f, 18g, 18a2, 18a3, 18a5–18a7, 22a1, 22a2, 22a3b, 22a3c, 23, 23a, 24, 25. [x] Done 2026-11-24 to 2026-11-28 (CM2-G9, G12 with PP and G12b, G11, FLICK, FAST, TUTHOOK, SUPQ, 14WR, LEAK22, HOOKSA, UI1, UI2, UI3D, UI3M, CM2-47, 47D2, 48, 50a; archives). Carried over: the group ID stays 0 (bonus hidden) until the owner supplies it.
18a. [x] CM2-SUP Supplier order panel as in the reference, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
18a1. [x] CM2-SUPC Queued client readings (CM2-SUP, A1, 45, GATEW, 14W), done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
18a4. [x] CM2-SUPP Phone and locale readings of the CM2-SUPC batch, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
19. [x] CM2-A1 Advent calendar, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
20. [x] CM2-45 Event framework and 1st Advent event, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
21. [ ] **CM2-G18 Audio: HQ radio, music, effects, volume** (code done 2026-12-02, sounds pending owner pick + Studio; plan `docs/plans/CM2-G18.md`) · L (per-player volume is a new persisted profile field; `planner-high`) · Depends: CM2-40. Scope: effects and effects volume (music and its volume: CM2-MUSIC; the HQ radio: 0h CM2-RADIO1). Goal and Accept: plan `docs/plans/CM2-G18.md` (the old entry text: `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`).
    - Planner 2026-12-02: step 0 found only Notice; the IDs and the Studio steps went to CM2-G18S, which ticks this line when the Studio steps 1-8 pass (IDs shipped 2026-12-03, queued).
21a. [x] CM2-UISCAN Clear the 9 pre-existing `ui_scan` hits, done 2026-12-02 (plan `docs/plans/CM2-UISCAN.md`), see `docs/archive/BACKLOG_DONE_2026-12-02_SLIM13.md`
21b. [x] CM2-G18S Effect sound IDs picked by the agents, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
22. [ ] **CM2-43 English-only strings and accessibility** · S · code, headless and desktop part done (be0adc9, 510a5c7); German locale and "+ N more" → CM2-RC10 live check (8) on the owner's phone (moved from 18a4 (h) 2026-12-03), which ticks this line. Full entry: archive.
   - Note (CM2-G14 review): bay labels (`BayFree`, `BayArriving`, `BayContents`) re-localize only on `AttributeChanged` while the server rewrites the English `Text` every 1 s, so a non-English client shows English on unchanged bays; fix before the language switch (re-localize on `Text` changes, or the server skips unchanged text).
22a. [ ] **CM2-UI Final UI redesign: own polished style** · M · split into 22a1–22a4 (planner 2026-11-27); ticked when all four pass (22a1, 22a2 done; open 22a3 through 22a3d, and 22a4). Full Accept (a)–(g), with the values of (b), (c), (e), (f) that 22a3d and 22a4 read: archive "Archived by CM2-BLIDX".
22a3. [ ] **CM2-UI3 Compact phone layouts** · M · part 1 done (plan `docs/plans/CM2-UI3.md`; (a), (c), (d)); (b) split into UI3D, UI3M (done) and UI3H; ticked when its phone readings pass (22a3d done 2026-12-02 by CM2-UIHALF: code done; its phone readings → CM2-RC10 live check (8), 2026-12-03). Full entry: archive.
22a3d. [x] CM2-UI3H Phone HUD at most 20 % of the screen, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
22a4. [ ] **CM2-UIP Phone and tablet readings of CM2-UI** · S · Depends: PC-14 (tablet), CM2-UIHALF (absorbed UI3H); narrowed 2026-12-03 to the tablet part (phone part of the RC7 UI PASS by the owner's real-phone reading; the UIHALF and PLACEBAR phone boxes → CM2-RC10 live check (8)). Full entry: `docs/BACKLOG_LATER.md`.
22b and 25a–25d, SLIM11 (after launch): full entries in `docs/BACKLOG_LATER.md`.
22b. [ ] **CM2-UI-TPL Swarve UI pack as an optional add-on in the template repo** · M · Depends: SPLIT-c. Full entry: `docs/BACKLOG_LATER.md`.
- 25a. [ ] **CM2-SPLIT-a Split Localization and WorldService** · M · Depends: CM2-50a. Full entry: archive.
- 25b. [ ] **CM2-SPLIT-b Split main.server, CustomerNpcService and StudioTestService** · M · Depends: CM2-SPLIT-a. Full entry: archive.
- 25c. [ ] **CM2-SPLIT-c Split CompanyStateService, BusinessState and their tests** · L (`planner-high`; save, money and inventory paths) · Depends: CM2-SPLIT-b. Full entry: archive.
- 25d. [ ] **CM2-SPLIT-d Split the other Luau files over 800 lines** · M · Depends: SPLIT-c. Full entry: `docs/BACKLOG_LATER.md`.
- [ ] **CM2-SLIM11 Protocol actions no code sends** · L · Depends: launch. Full entry: `docs/BACKLOG_LATER.md`.

**Gate C — December scope by Sun 2026-12-06, in CM2-RC10** (owner 2026-12-02, second decision; 12-13 briefly): notes and full entries in `docs/BACKLOG_LATER.md` (CM2-SLIM run 13, 2026-12-02).
- [x] CM2-STAFF2 Two all-round Lot Workers, more staff earlier, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
- [x] CM2-SHOPVIS Robux shop that makes players want to buy, done 2026-12-03 (code `31d9d23`; Studio steps 1-5 queued, rewritten by CM2-SHOPSCROLL), see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
26a. [x] CM2-35a Lot appeal and server sales stats, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
26b. [x] CM2-35b Analytics tab, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
26c. [x] CM2-35c Decor appeal, sightseers and tips, done 2026-12-03 (Studio PASS), see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
27. [x] CM2-32/33a Layout tile and layout mode for decor and the Cocoa Machine, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
27a. [x] CM2-G9c Lot Manager at the HQ computer, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
27b. [x] CM2-G9d-a HQ 2 species, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
27b3. [x] CM2-G9d-c HQ 3/4 species, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
27b2. [ ] **CM2-G9d-b Checkout stations 2 and 3** · L + MODEL · Depends: G9d-a, STAFF2; lane 1, after the ad. Full entry: `docs/BACKLOG_LATER.md`. **Status: wip: code on `wip/CM2-G9d-b` @ 0ed3fe0, not merged (owner: no merge before RC10); schema 31; headless 1548/1548; Studio step 104 and a full run after RC10 (Launch order item 3, step 2).** Plan: `docs/plans/CM2-G9d-b.md` (on the branch).
27c. [ ] **CM2-32/33b Free HQ move in layout mode** (OWNER DECIDED) · L (`planner-high`) · Depends: CM2-32/33a, CM2-G9c, CM2-G9d-b, CM2-STAFF2; schema 32; lane 1. Full entry (goal, accept): `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`. **Status: wip: code on `wip/CM2-32-33b` @ f2c10e4 (stacked on `wip/CM2-G9d-b`), not merged; schema 32; headless 1566/1566; Studio step 105 and a full run after RC10 and the G9d-b merge (Launch order item 3, step 3).** Plan: `docs/plans/CM2-32-33b.md` (on the branch).
27d. [ ] **CM2-32/33c Decorate inventory search, clear all and stock zones** (rest of the old CM2-32/33 entry) · L · Depends: CM2-32/33a. After the ad (row `later`). Goal and accept: the old entry in `docs/BACKLOG_LATER.md` minus what DECO1, DECO3, 32/33a and 32/33b deliver.
28. [x] CM2-45b 2nd Advent event content, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
29. [x] CM2-28 Balance pass and anti-exploit economy tests, done 2026-12-03, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
30. [x] CM2-45c 3rd and 4th Advent event content, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`
30a. [x] CM2-50FIX Full-run failures of CM2-50 run 2, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
31. [ ] **CM2-50 Final integration and regression** · S · Depends: everything done before. Accept: full Studio script PASS on the release commit, recorded in PROGRESS.md. **Status 2026-12-04 (latest, after CM2-BUS Amendment 1):** full run 110/111 at 89a8a04 (src and tests identical to 08b3e61; Studio a854a9ef, real Rojo sync, 2683 s); steps 101, 102, 103 PASS (bus fixed); only FAIL 37 NPC_WALK `visit:3 snapped 1 time(s): WalkingToCar@(15.1,32.7)->(17.0,33.0)`, solo 0/3 snaps (3 x `only {"37"}` 14/14), so the known flake CM2-NPCSNAP (`later`, not pulled before the freeze, owner ruling via the base chat); not ticked, CM2-RC10 repeats the full run on the release commit. **Status 2026-12-03 (after CM2-50FIX):** full run 108/108 PASS at ab097a4 (smoke 13/13, beat max 0.6 s); not ticked: the acceptance names the release commit, so CM2-RC10 repeats the full run at the freeze (it also covers the DECOPICS/OWNEDART wiring). **Status 2026-12-03 (before the fix):** full run 2026-12-03 at 4a0a558 (25HANG): 100/108, persistent FAIL 16, 37, 78, 94; flaky 11/14/54; not ticked, fix task follows; steps 97 and 100 PASS. **Earlier status 2026-12-03:** full run 107/108 on 17c40bf (2026-12-03), step 97 flake fixed by CM2-97FIX (Studio PASS 2026-12-03; confirmation = 97 and 100 PASS in the next full run), repeat at the freeze (CM2-RC10 repeats it on the release commit).

**RC10 owner feedback (owner playtest 2026-12-03 15:08; order: Launch order item 1a; lane 2; screenshots `docs/art/owner-feedback/2026-12-03/`):**
- [x] CM2-SHOPART6 Cut and wire the Batch-6 shop pictures, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-TOASTFIT Centre toast fits its text, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-GOALPOP Goal banner only when a goal is new; "!" on the Quests tile, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-SHOPSCROLL Shop as one scrolling list, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-LAYOUTCAM Overhead camera in layout mode, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-NETANIM Tree visibly goes through the netting machines, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-ARTPP ArtLibrary uses ArtRoot when the PrimaryPart is nil, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-SPAWNPOP Spawn pop-ups open 5 s later, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-25HANG Full run stalled at step 25 SAVE_SWITCH, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-97FIX Step 97 APPEAL_STATS fails in the full Studio run, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-PCSETICONS Pictures in the lot computer settings menu, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`

**Advent and welcome-card wishes (owner 2026-12-03 ~18:35-19:20; order: Launch order item 1b; RC10, before CM2-50):**
- [x] CM2-ADVRULES Advent: missed doors lapse, Limited decor on the Advent Sundays, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-ADVREVEAL Centre-screen reveal when an Advent door opens, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-WBCARD "Welcome back!" card fits its text, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-HUDTILE10 Left HUD tiles 10 % larger, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-DECOPICS Cut and wire the owner's reveal symbols and 25 decor pictures, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`

**"Owned" picture and larger supplier rows (owner 2026-12-03 ~19:50; order: Launch order item 1c; RC10, before CM2-50):**
- [x] CM2-SUPPROWS Supplier tree rows: larger text and pictures, text moved right, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-OWNEDART Picture for every "Owned" state, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`

**Favorite, invite, Advent for new players, community boost (owner 2026-12-03 ~21:30; order: Launch order item 1d; RC10, before CM2-50):**
- [x] CM2-ADVNEW Advent: doors before a new player's first day are not "Missed", done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-COMMBOOST Community boost: join the group, x2 cash for 30 minutes, pop-up after 12 min, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-FAVPROMPT Favorite prompt after goal 2, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-INVITE "Invite friends" button in the Team/Saves panel, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`

**Customer cars on the village road (owner 2026-12-03 ~22:15; order: Launch order item 1e; RC10, before CM2-50):**
- [x] CM2-TRAFFIC Customer cars drive the village road; ambient traffic, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`

**Bus and VIP guest (owner 2026-12-03 ~22:30; order: Launch order item 1f; RC10, after CM2-TRAFFIC, before CM2-50):**
- [x] CM2-BUSART Village bus model, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-BUS Bus on the village road; passengers walk in, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-VIPCARART VIP sports car model, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-VIPLOOK Rich VIP guest look, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [x] CM2-VIP VIP guest: pay 5 Robux, he buys one tree at 10x, done, see `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md`
- [ ] **CM2-VIPID Set the VIP Guest product ID** (planner 2026-12-04, Danach of PC-39; RC10 scope if done by the freeze) · S (one config line, no plan; purchase path, so Studio now) · Depends: PC-39 (the owner's chat line "PC-39: VIP Guest ID <n>"). Goal: the VIP offer works live in RC10. Do: add `VipGuest = <n>,` to `CREATED_IDS` in `src/shared/ShopConfig.lua`; nothing else. Accept: (a) `lune run tools/check.luau` PASS; (b) Studio: smoke PASS, step 53 SHOP_GUARD PASS (no VIP card in any shop tab), step 102 VIP_GUEST PASS, and `MarketplaceService:GetProductInfo(<n>, Enum.InfoType.Product)` returns `PriceInRobux` 5 and `Name` "VIP Guest"; (c) the real purchase is CM2-RC10 live check (9). Not done by the freeze: the VIP ships hidden and this line goes into the first update after the ad.
- [ ] **CM2-EVENTART Cut and wire the Batch-13 event pictures** (owner delivered `assets/ui/raw/icon_sheet_13.png` 2026-12-04, his RC10 feedback „immer noch keine Bilder für Events“; DECISION_LOG "post-Christmas season, rebirth …", last bullet; RC10 scope if done and green by the freeze, else after the ad from `wip/CM2-EVENTART`) · M (art cut plus client wiring in three places; plan by `planner`) · Depends: the sheet (delivered); PC-43 (owner upload) for steps 2-3. Goal: the event window, the community pop-up and the VIP toast show the owner's pictures; while a key has no upload, today's look stays. Do: (1) cut `icon_sheet_13.png` (3×2, already named so; raw sheet stays an untracked owner file, never staged, moved or overwritten) with `tools/ui/cut_raw.py` (ART_NAMES) in table order into the 6 PNGs of `docs/art/OWNER_UI_PROMPTS.md` Batch 13 (`event_candlelight`, `event_frost`, `event_fair`, `event_christmaseve`, `community_boost`, `vip_guest`; 1024×1024, alpha cleaned like CM2-SHOPART6 / CM2-DECOPICS); commit the cut outputs; the reviewer tells the chat „Batch 13 geschnitten“ (PC-43 starts); (2) after PC-43: `lune run tools/ui/ui_assets.luau generate` writes the 6 `art_*` keys; (3) wiring, each only when `UiSkins.content(key)` is set: `EventShopPanel` header icon by the running event id (Advent1 → `art_event_candlelight`, Advent2 → `art_event_frost`, Advent3 → `art_event_fair`, Advent4 → `art_event_christmaseve`; without it `art_tile_event` if set, else today's glyph) and the pack row picture by item key (CandlelightPack, FrostPack, FairPack, ChristmasEvePack; no picture without the key); a picture slot in `CommunityPopup.client.lua` (`art_community_boost`); the `vipArrived` toast badge (`art_vip_guest` instead of the green check; the plan finds the toast renderer). Accept: (a) headless test of the event-id and item-key → key maps with the nil fallback; `ui_assets.luau check`, `lune run tools/check.luau` PASS, ui_scan 0; (b) client only: no server, remote, save or schema change; kid-simple rules (no new text; any new string only via `Localization.lua`); (c) Studio desktop 1564x730 with the art uploaded: event window header and its pack row show the running event's picture (Studio hook for the event id, all four ids), the community pop-up shows its picture, the VIP toast shows the hat; with the keys absent today's look (fallback check); phone 844x390 in the CM2-RC10 phone check (8); (d) standard checks.

**Owner playtest feedback ~17:40 (2026-12-04; DECISION_LOG "Advent reveal and Analytics chart look bad …"; screenshots `docs/art/owner-feedback/2026-12-04/`; RC10 must-have (owner ~17:50: „Was ich dir gerade gesagt habe, soll auch noch vor Release rein.“); if not green at the freeze, hasseln tells the base chat and it ships with its switch or fallback off (today's behaviour), never off `main` without that call):**
- [ ] **CM2-NETSELF Player nets a tree at the machine himself** · L (cause not known; netting order state and hold lock) · Depends: none. Goal: the player brings an un-netted tree to the netting machine, gets a prompt, sees the short net animation and carries a netted tree, with or without a Netter and with the manual or the electric machine. Do: (1) reproduce in Studio on a late save (electric machine owned, Netter employed) and record the cause first; lead: `CompanyNetting.beginHold` returns `UseRack` once `ElectricNetting.owned(state)`, and `WorldLabels` `refreshNetPrompts` shows the NetTree prompt only while carrying an un-netted tree; (2) fix so the player path works on both machines (the plan rules how the electric machine and the rack share it with the Netter, `MachineBusy` stays); behind a `GameConfig` switch the plan names, off = today's behaviour. Accept: (a) headless tests: player hold and net succeed on the manual and on the electric machine; a tree held by the Netter answers `MachineBusy`; `AlreadyNetted`, `NotCarrying` unchanged; `lune run tools/check.luau` PASS; (b) no save schema change; remotes keep `{ok, errorCode, revision, data}` and their rate limits; (c) Studio desktop now (inventory-like order state): fresh save and late save with the electric machine and a Netter: carry a tree to the machine, the prompt shows, hold, animation plays, the tree is netted and sells as netted; the Netter still nets the rack trees; (d) standard checks.
- [ ] **CM2-ADVREVEAL Advent door reveal for small kids** · M (reveal animation and reward-type mapping across `AdventReveal.lua` and `AdventPanel.lua`) · Depends: none. Goal: a 5-year-old sees at a glance what the door gave (screenshot `advent-reveal.webp`: hourglass with "15 min", small line "Door 4: +15 min Cash Rush!"). Do: per reward kind (cash, reputation, boost, decor, special; `Localization` `adventGot*`): a big reward picture (boost: the Cash Rush art glowing with "x2") and one short big word (e.g. "CASH RUSH!", "x2 CASH!", "+$500!"); no minutes and no small print; a boost timer at most as a small bar or ring; burst, sparkles, a bounce, short ("cool aber nicht zu übertrieben"); the reward line under the calendar becomes a big icon-plus-word row. New text only via `Localization.lua` keys; fallback: a client flag the plan names restores today's reveal. Accept: (a) headless test of the reward-kind → picture and word map for all 24 doors (no nil, no minute string); `lune run tools/check.luau` PASS, ui_scan 0; (b) client only: no server, remote, save or schema change; (c) Studio desktop 1564x730: open a door of each kind via the Studio hook: big picture, one big word, no minutes, effect under ~1.5 s, then the calendar shows the big reward row; phone 844x390 in the CM2-RC10 phone check (8); (d) standard checks.
- [ ] **CM2-ANALYTICSBARS Real "Trees sold per day" chart** · S (client UI in `LotManagerTabs/AnalyticsCharts.lua`) · Depends: none. Goal: the chart reads like a chart (screenshot `analytics-bars.webp`: flat dark-green bars floating with big gaps, no day labels). Do: one fixed slot per day with a day label under it ("D92" style or weekday, plan decides by the data the tab has); rounded bars with a gradient in the UiKit game palette and the value on top; zero days as a small stub with "0"; today's bar highlighted; a baseline; the stat cards and the Today / 7 days / All time tabs stay; no switch (client-only chart, low risk). Accept: (a) headless test of the slot layout: 7 slots for 7 days including zero days, today flagged, heights scale to the max; `lune run tools/check.luau` PASS, ui_scan 0; (b) client only; (c) Studio desktop 1564x730 on a save with gaps: each tab shows labelled slots, stubs for zero days, today highlighted; phone 844x390 in the CM2-RC10 phone check (8); (d) standard checks.

**MODEL tasks** (rules, done list, CM2-ARTREF, CM2-44, owner requests 2026-11-26 incl. CM2-13D): full text in `docs/BACKLOG_LATER.md`.
- [ ] **CM2-ARTREF Look check of the modelled art against the reference screenshots** · MODEL · Depends: PC-1. Full entry: `docs/BACKLOG_LATER.md`.
- [x] CM2-44 Art pass and removal of all Codex/CC0 models, done, see `docs/archive/BACKLOG_DONE_2026-12-03_FEEDBACK.md`

**After launch**, unapproved owner ideas and the **Version 2 update**: full text in `docs/BACKLOG_LATER.md`.
32. [ ] **CM2-R4 Strict Luau types for all of `src/shared`** · S · Depends: the Roblox definitions file in CI. Accept: `luau-lsp analyze` passes for all `src/shared` modules in CI.
33. [ ] **CM2-GAMEPAD Gamepad support** (PRODUCT_SPEC: after launch) · M. **Status: wip: code on `wip/CM2-GAMEPAD` @ 69722e3, not merged (owner: no merge before RC10); headless 1528/1528; Studio GP1-GP4 pending (plan `docs/plans/CM2-GAMEPAD.md` on the branch); first merge after the ad (Launch order item 3, step 1).**
33a. [ ] **CM2-GAMEPAD2 Gamepad cursor for layout mode** · M · Depends: CM2-GAMEPAD (merged). Full entry: `docs/BACKLOG_LATER.md`.
34–35. CM2-LANG and CM2-XSERVER dropped by the owner 2026-12-03 (DECISION_LOG "drop language switch, tree moving and cross-server"); text in `docs/archive/BACKLOG_DONE_2026-12-03_DROPPED.md`.
36. [x] **CM2-G17 Season pass** · S · Done 2026-12-04: design doc `docs/plans/CM2-G17.md` ("Snowfall Pass", free track on, premium track designed but off; one open owner decision: premium and Skip tier, prices). Follow-ups filed 2026-12-04 as `later` rows 36a-36d. Full entry: `docs/BACKLOG_LATER.md`.
36a. [ ] **CM2-G17a Season pass core: Stars, profile field, free-track claim** · L (`planner-high`; schema bump and migration, rewards) · Depends: CM2-G17, CM2-32/33b merged (next free schema). Full entry: `docs/BACKLOG_LATER.md`.
36b. [ ] **CM2-G17b Season pass panel and rail button** · M · Depends: CM2-G17a. Full entry: `docs/BACKLOG_LATER.md`.
36c. [ ] **CM2-G17c "Snowfall Lantern" season decor model** · MODEL · Depends: CM2-G17. Full entry: `docs/BACKLOG_LATER.md`.
36d. [ ] **CM2-G17d Season pass premium track and Skip tier** · L (`planner-high`; paid products) · Depends: CM2-G17a, CM2-G17b, owner approval and product IDs (open owner decision: premium and Skip tier, prices). Full entry: `docs/BACKLOG_LATER.md`.
37. CM2-ROLLS Paid random rolls dropped by the owner 2026-12-03 ~22:15 (DECISION_LOG "season pass later, rolls and gift dropped, cars in RC10").
37a. [ ] **CM2-47D1 Confirm gamepass ownership before granting** (optional hardening, low priority; planner 2026-11-28) · L (purchases; `planner-high`) · Depends: CM2-50. Full entry: archive "Archived by CM2-BLIDX".
37b. [ ] **CM2-LOC13 Add the remaining Roblox auto-translation languages** · S · Depends: launch, B5.5. Full entry: `docs/BACKLOG_LATER.md`.
37c. CM2-TRAFFIC moved to Launch order item 1e (owner 2026-12-03 ~22:15); entry under "Customer cars on the village road".
37d. [ ] **CM2-NPCSNAP Customer snaps at the queue corner** · L · Depends: CM2-RC4. Full entry: `docs/BACKLOG_LATER.md`.
38. [ ] **CM2-V2-SPT Robux special trees orderable** · L · Depends: CM2-SUP, CM2-G9d-a; after the ad, merged together with CM2-FIRSMALL-B (Launch order item 3, step 4). Full entry: archive "Archived by CM2-BLIDX".
39. [ ] **CM2-V2-PDC Premium decor works** · L + MODEL · Depends: CM2-32/33a. Full entry: archive.
40. CM2-V2-MOVE dropped by the owner 2026-12-03 (same DECISION_LOG entry); text in `docs/archive/BACKLOG_DONE_2026-12-03_DROPPED.md`.
44. CM2-V2-GIFT Gift button dropped by the owner 2026-12-03 ~22:15 (DECISION_LOG "season pass later, rolls and gift dropped, cars in RC10"); no gifting feature.
45. [ ] **CM2-V2-QSKIP Skip a quest for 5 Robux** · M (Robux) · Depends: CM2-G11. Full entry: archive.
46. [ ] **CM2-GROUPXFER Transfer the experience to the community NugatIndustries (group 140777119)** · S · Depends: after the ad ends Thu 2026-12-10 09:00 CET. Full entry: `docs/BACKLOG_LATER.md`.
47. [ ] **CM2-NOTIFY Send experience notifications** (Danach of PC-32) · L (`planner-high`; Open Cloud key in the secrets store, HttpService, rate limits) · Depends: PC-32, CM2-ONB5. Full entry: `docs/BACKLOG_LATER.md`.
48. [ ] **CM2-SEASON2-D Post-Christmas season design** (owner 2026-12-04 ~17:10, top post-ad priority) · L (`planner-high`; design doc, settles the save question) · Depends: CM2-RC10 published. Full entry: `docs/BACKLOG_LATER.md`.
48a. [ ] **CM2-SEASON2-a Season switch and goods catalog core** · L (`planner-high`; goods, supplier, stock and sale paths; schema 33 only if SEASON2-D needs it) · Depends: CM2-SEASON2-D. Full entry: `docs/BACKLOG_LATER.md`.
48b. [ ] **CM2-SEASON2-b Winter goods models** · MODEL · Depends: CM2-SEASON2-D. Full entry: `docs/BACKLOG_LATER.md`.
48c. [ ] **CM2-SEASON2-c Winter decor, New Year events and winter UI pictures** · M · Depends: CM2-SEASON2-a, CM2-SEASON2-b. Full entry: `docs/BACKLOG_LATER.md`.
49. [ ] **CM2-REBIRTH Rebirth: reset the market for a permanent cash bonus** (owner 2026-12-04 ~17:10) · L (`planner-high`; save reset, money multiplier, schema 34) · Depends: CM2-RC10 published, CM2-SEASON2-D. Full entry: `docs/BACKLOG_LATER.md`.
50. [ ] **CM2-DELIVERY Tree delivery van to village houses** (owner 2026-12-04 ~17:10; `later`, no work now) · L · Depends: CM2-SEASON2 and CM2-REBIRTH merged. Full entry: `docs/BACKLOG_LATER.md`.
51. [ ] **CM2-VISIT Visit and rate other players' markets, rating leaderboard** (owner 2026-12-04 ~17:10; `later`, no work now) · L · Depends: CM2-SEASON2 and CM2-REBIRTH merged. Full entry: `docs/BACKLOG_LATER.md`.

### Owner inputs that unblock tasks
Open: PC-39 (VIP Guest product ID → CM2-VIPID, RC10 live check (9)), PC-43 (Batch-13 upload → CM2-EVENTART steps 2-3), PC-12 (→ CM2-49T), PC-14 (→ CM2-UIP), PC-1 (→ CM2-ARTREF), PC-29 (default 25 ships), PC-32 (→ CM2-NOTIFY, later), after the RC10 publish PC-41 (→ CM2-BREAKART2 L1) and PC-42 (→ CM2-FIRSMALL-B L1); open owner decision: CM2-G17d premium track and Skip tier and their prices; friends-test players (line 15), liked/disliked UI screenshots in `docs/art/ui-reference/` (22a, optional); the video/trailer idea waits for owner OK. Resolved PC entries: "Für den Owner am PC", `Erledigt`.

## Milestone gates
- P0: tools, unit tests, safe persistence and network foundation.
- P1: order -> delivery -> display -> NPC checkout -> rejoin playable in Studio.
- P2: realistic demand, customer behavior and staff automation.
- P3: upgrade/decor/quests/analytics implemented and persisted.
- P4: shared company, UI, input and localization verified.
- P5: original art polish, seasonal event, security and QA; no release without approval.
