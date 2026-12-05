# Backlog done and superseded text, moved verbatim 2026-12-05 (planner, owner decision ~10:45 "post-ad tasks before the ad"; CM2-SLIM method)
Source: `docs/CLAUDE_BACKLOG.md` @ b5286ac. Lines in their original order; the PC entries PC-41, PC-42 and PC-44 before the timing change stay in git history (b5286ac).

- **Next run** (planner, CM2-SLIM run 21, 2026-12-05; done step cut by run 22): hasseln step 1 checks the open PC entries, then picks from `docs/BACKLOG_INDEX.md` (CM2-DECORPLACE, CM2-LAYOUT5, CM2-PLACEGHOST merged to `main` 2026-12-05 on hook evidence, batch in "Studio-Test ausstehend"; then CM2-49T after PC-12, CM2-UIP after PC-14, CM2-ARTREF after PC-1, CM2-50); **at the code freeze Sun 2026-12-06 about 12:00 CET hasseln stops picking and runs CM2-RC10**; after the publish and the ad: Launch order items 1 (end) and 3. A task not done and green by the freeze stays on `wip/<ID>`. Parallel code sessions: disjoint files, next free schema 33. Previous wording: archives SLIM22, SLIM21.

0e-0i. **Done items 0e (cleanup, onboarding), 0f (kid-simple UI), 0g (netting machine), 0h (decorations, hot chocolate machine), 0i (HQ art upgrade)**: all on `main` and shipping in CM2-RC10; their orders and rules verbatim: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md` (section "Launch items 0e-0i"). Kid-simple UI rules 1-7: PRODUCT_SPEC top bullet "Kid-simple UI".

1. **Pick order to the freeze** (planner refresh 2026-12-04, done steps trimmed by CM2-SLIM run 21; owner 2026-12-02 "one release before the ad"): open, in order: (CM2-DECORPLACE, CM2-LAYOUT5, CM2-PLACEGHOST done 2026-12-05, merged on hook evidence) CM2-DECORBADGE-ART after PC-46 → **CM2-49T** (PC-12 after TUT5; a time > 3:00 files an M fix task right after line 14) → **22a4 CM2-UIP** (PC-14, owner at the PC; ticks 22a and CM2-VIBE4 with the RC10 phone check) → **CM2-ARTREF** (PC-1; a deviation becomes a MODEL rework with an owner upload after the freeze) → readings rows (G18, 49, 43, UI3, UI, VIBE4: ticked by their readings, no pick) → **CM2-50** (status 110/111 at 89a8a04, only the step 37 flake) → **CM2-RC10** at the freeze (Sun 2026-12-06 about 12:00 CET; it repeats the full run on the cut SHA). Any M fix task filed for a FAIL goes right after the failing line. The friends test (line 15) stays optional. After the publish (from ~17:00 CET): PC-41 → CM2-BREAKART2 L1 and PC-42 → CM2-FIRSMALL-B L1, each on its wip branch, nothing merged. Done steps (residuals in "Studio-Test ausstehend") and full wording: archives SLIM22, SLIM21, SLIM19.

1a-1f. **Owner-feedback batches of 2026-12-03** (RC10 owner feedback, Advent and welcome-card wishes, "Owned" picture and supplier rows, favorite/invite/Advent for new players/community boost, customer cars, bus and VIP guest): all done except CM2-49T; Studio residuals in "Studio-Test ausstehend" (with each switch-off hotfix). Lane notes, freeze-risk rules and orders verbatim: `docs/archive/BACKLOG_DONE_2026-12-04_SLIM18.md` (section "Launch order items 1a-1f"); this line before the trim: archive SLIM21.

2b. **RC10 wip exception** (planner 2026-12-04, PC-45): done 2026-12-05: CM2-VIPID, CM2-DECORECON-a and CM2-PRICES are merged to `main` (6ec2cce, 87e94fd, 9be89a7) with their Studio steps passed and are in the RC10 cut. Full wording: archive SLIM21.

2a. **Owner feedback 2026-12-05 ~01:35, ~01:45 and ~01:55 (before the freeze)** (planner 2026-12-05; DECISION_LOG 2026-12-05; order base chat ~02:15): open: CM2-DECORBADGE-ART follows PC-46 (optional owner picture). **Done 2026-12-05:** CM2-DECORPLACE (merge 7d3da0e), CM2-PLACEGHOST (merge 9f0d0ea), CM2-LAYOUT5 (merge 40dc691), all three merged on hook evidence (base-chat ruling 2026-12-05), real-click batch in "Studio-Test ausstehend"; CM2-DECORBADGE (73fb418), CM2-PLACEBAR-CLOSE (7e40d70), CM2-STORMPLUS (3156377), CM2-TUT5 (merge c124120; supersedes the content of line 14 CM2-49, 49T times the new tutorial), CM2-CHECKOUTCARRY (merge 34cc030); their residual checks sit in "Studio-Test ausstehend". Full wording: archive SLIM21.

2. Then **Gate C** (N6): owner 2026-12-02: the whole December scope (Gate C through CM2-50; rows `later` and `owner` excluded) is the target for CM2-RC10 on Sun 2026-12-06; what misses the freeze ships after the ad. Done history (G18S, the RC8 hold, CM2-45c): archive SLIM21.

3. **Post-ad merge order** (planner 2026-12-04; owner rule: no wip merge into `main` before RC10; starts Thu 2026-12-10 09:00 CET, when the ad ends; each merge needs its Studio test before it is pushed to `main`; hotfixes during the ad go first): (1) **CM2-GAMEPAD** (`wip/CM2-GAMEPAD` @ 69722e3; Studio GP1-GP4) → (1b) **CM2-DECORECON-m and -b** (owner 2026-12-04 ~18:30, confirmed „sind ok“: first post-ad update, before SEASON2; `wip/CM2-DECORECON-b`, stacked on `wip/CM2-DECORECON-a` if -a missed RC10, merged together; no schema bump; Studio step 51c plus 51, 91, 100; CM2-DECORECON-ID follows after PC-44 as its own S update) → (2) **CM2-G9d-b** (`wip/CM2-G9d-b` @ 0ed3fe0, schema 31; Studio step 104, then a full run) → (3) **CM2-32/33b** (`wip/CM2-32-33b` @ f2c10e4, stacked on G9d-b, schema 32; Studio step 105, then a full run) → (4) **CM2-SEASON2** (`wip/CM2-SEASON2`; owner 2026-12-04 ~17:10, top post-ad priority: SEASON2-D design docs on `main` from the RC10 publish, a-c code on the branch from `main`, files disjoint from the chain above where possible, schema 33 only if SEASON2-D needs it; Studio per its plans plus a full run; target published by Sun 2026-12-20, flips by itself 2026-12-26 00:00 UTC) → (5) **CM2-FIRSMALL-B** together with **CM2-V2-SPT** (`wip/CM2-FIRSMALL-B` @ 1cf3b83 after PC-42; step 64 PASS) → (6) **CM2-BREAKART2** (`wip/CM2-BREAKART2` after PC-41; L2 docs, L3 step 45; art only, may go earlier with any merge once its Studio step passes) → (7) **CM2-REBIRTH** (`wip/CM2-REBIRTH` from `main`, schema 34, or 33 if SEASON2 takes none; Studio per its plan plus a full run). Then the `later` rows in index order (CM2-DELIVERY and CM2-VISIT first, owner order); CM2-G17a-d only when the owner schedules the season pass. Workflow rows (planner 2026-12-05, base-chat research `docs/research/2026-12-05_WORKFLOW_RESEARCH.md`, owner ~02:15 "results go to hasseln"): CM2-WF-ART3D feeds the SEASON2 design before CM2-SEASON2-b; CM2-WF-HEADLESS and CM2-WF-UIART follow REBIRTH in the index order; WF-HEADLESS step 1 and WF-ART3D may run earlier as fallback work (Studio down or a task waiting), never ahead of a pre-freeze row. W4 (usage and config: hooks, cache TTL, CLAUDE.md slimming, Haiku for mechanical steps) is the base chat's own after the RC10 publish, not a row; no agent touches `.claude/` for it.

**Ticked tasks:** the grouped `[x]` lists of CM2-SLIM run 19 (launch items 0d-0i, Gates B and C, items 1a-1f) are verbatim in `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`, the single pointer lines in `docs/archive/BACKLOG_DONE_2026-12-04_SLIM19.md`; the `[x]` lines of CM2-DECORBADGE, CM2-PLACEBAR-CLOSE, CM2-RECEIPTCAP, CM2-STORMPLUS, CM2-CHECKOUTCARRY, CM2-TUT5, CM2-VIPID, CM2-EVENTART, CM2-PRICES and CM2-DECORECON-a (done 2026-12-04 and 2026-12-05) in `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM22.md`. A newly ticked task adds its own `[x]` line under its section as before.

48b. [ ] **CM2-SEASON2-b Winter goods models** · MODEL · Depends: CM2-SEASON2-D. Full entry: `docs/BACKLOG_LATER.md`.

- **Post-ad wip branches** (not on `main`; after RC10 in the merge order of Launch order item 3, which names each branch and SHA; each merge needs its Studio test before the push to `main`): CM2-GAMEPAD plan steps GP1-GP4 plus the check that the hint positions (they add `GetGuiInset()`) sit right; CM2-G9d-b step 104 and CM2-32/33b step 105, each plus `runPlaytest {mode = "full"}` after its merge; CM2-BREAKART2 L3 step 45 and CM2-FIRSMALL-B step 64 with CM2-V2-SPT after their uploads (PC-41, PC-42). Full wording (plans, headless counts, schemas): archive SLIM21.

## PC-50, PC-42 and PC-41 as they stood on `main` before the owner's upload confirmation ("alle modelle sind hochgeladen", 2026-12-05); moved verbatim by the reviewer/docs

### PC-50 Neun Premium-Deko-Modelle hochladen (CM2-DECORECON-m L1)
- Status: offen (jetzt, vor dem Freeze So 2026-12-06 ~12:00 CET, in der Merge-Reihenfolge (Owner 2026-12-05 ~10:45: die Nach-Werbung-Aufgaben kommen vor die Werbung); du musst am PC sein)
- Quelle: Kopie vom Zweig `wip/CM2-DECORECON-b` @ b077be8 (dort steht der Eintrag noch mit „nach dem RC10-Publish“); hier auf `main`, damit du ihn heute siehst; Zeitpunkt an den neuen Umfang angepasst
- Art: zugriff
- Problem: Die 9 Robux-Dekorationen liegen fertig als Quelle auf `wip/CM2-DECORECON-b` (nicht auf `main`; m1 `f77fbcf`, m2 `4ce3120`, m3 `b1af231`); Uploads machst du in Batches, die Agenten führen sie nicht aus (DECISION_LOG 2026-12-03 „art uploads run by the owner in batches“). Die Modelle gehen mit CM2-DECORECON-b live, noch mit RC10, wenn alles bis zum Freeze grün ist, sonst mit dem nächsten Update.
- Deine Schritte:
  1. Jetzt PowerShell öffnen.
  2. Diese Zeile einfügen und ausführen:
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\decorecon-b wip/CM2-DECORECON-b; cd .claude\worktrees\decorecon-b; foreach ($d in "LanternBoardwalk","FarmTruck","SnowGlobe","WorkshopElf","ToyTrain","SnowMaker","FatherChristmas","PhotoCorner","VillageExpress") { lune run tools/art/art.luau build "Decor/Decor$d" }`
     Meldet Git, dass `wip/CM2-DECORECON-b` schon in einem anderen Ordner ausgecheckt ist: statt `git worktree add …` mit `cd` in den genannten Ordner wechseln und nur die `foreach`-Schleife ausführen.
  3. Im Chat schreiben: „PC-50 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: auf `wip/CM2-DECORECON-b` existieren die 9 Dateien `assets/art/rbxm/Decor/Decor*.rbxm`, und jede der 9 `asset.json` hat einen `upload`-Block mit `modelAssetId` und `"version": 2`.
- Blockiert: CM2-DECORECON-m L1, danach CM2-DECORECON-b Studio-Schritt 51c
- Danach: der Reviewer führt `art.luau verify` aus (0 pending, 0 failed), committet `.rbxm` und `upload`-Blöcke auf dem Zweig, trägt die Asset-IDs in MODEL_INTEGRATION ein und pusht; Merge in `main` mit CM2-DECORECON-b (Launch order Punkt 3, Schritt 1)
- WIP-Branch: wip/CM2-DECORECON-b
- Seit: 2026-12-05, planner

### PC-42 Vier Sonderbaum-Modelle hochladen (CM2-FIRSMALL-B L1)
- Status: offen (jetzt, vor dem Freeze So 2026-12-06 ~12:00 CET, in der Merge-Reihenfolge (Owner 2026-12-05 ~10:45: die Nach-Werbung-Aufgaben kommen vor die Werbung))
- Art: zugriff
- Problem: Small und Medium der zwei Sonderbäume (Frostcrown Fir, Hollyberry Spruce) liegen fertig als Quelle auf `wip/CM2-FIRSMALL-B` (`1cf3b83`); den Upload führen die Agenten nicht aus (wie PC-33). Die Modelle gehen mit CM2-V2-SPT live (mit RC10, wenn beide bis zum Freeze grün sind, sonst mit dem nächsten Update).
- Deine Schritte:
  1. Jetzt PowerShell öffnen.
  2. Diese Zeile einfügen und ausführen:
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\firsmall-b wip/CM2-FIRSMALL-B; cd .claude\worktrees\firsmall-b; foreach ($a in "FrostcrownFir","HollyberrySpruce") { foreach ($g in "Small","Medium") { lune run tools/art/art.luau build "Trees/$a/$g" } }`
     Meldet Git, dass `wip/CM2-FIRSMALL-B` schon in einem anderen Ordner ausgecheckt ist: statt `git worktree add …` mit `cd` in den genannten Ordner wechseln und nur die `foreach`-Schleife ausführen.
  3. Im Chat schreiben: „PC-42 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: auf `wip/CM2-FIRSMALL-B` existieren die 4 Dateien `assets/art/rbxm/Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium}.rbxm`, und jede der 4 `asset.json` hat einen `upload`-Block mit `modelAssetId`.
- Blockiert: CM2-FIRSMALL-B (L1; L2 wartet ohnehin auf CM2-V2-SPT)
- Danach: CM2-FIRSMALL-B L1: der Reviewer führt `art.luau verify` aus (141 integrated, 0 pending), committet `chore: upload special tree Small/Medium models (CM2-FIRSMALL-B)` auf dem Zweig und pusht; L2 (Merge) mit CM2-V2-SPT (Launch order Punkt 3, Schritt 2)
- WIP-Branch: wip/CM2-FIRSMALL-B @ 1cf3b83
- Seit: 2026-12-04, planner

### PC-41 Lagerfeuer mit viertem Sitz hochladen, Version 3 (CM2-BREAKART2 L1)
- Status: offen (jetzt, vor dem Freeze So 2026-12-06 ~12:00 CET, in der Merge-Reihenfolge (Owner 2026-12-05 ~10:45: die Nach-Werbung-Aufgaben kommen vor die Werbung))
- Art: zugriff
- Problem: Der zweite Holzhocker am Pausen-Lagerfeuer (damit der Netter sitzt) ist als Quelle fertig auf `main` (`aad3814`); Uploads machst du in Batches, die Agenten führen sie nicht aus (DECISION_LOG 2026-12-03 „art uploads run by the owner in batches“). Der Upload ändert das Live-Spiel nicht; das Modell geht mit RC10 live, wenn L1 bis L3 bis zum Freeze grün sind, sonst mit dem nächsten Update.
- Deine Schritte:
  1. Jetzt PowerShell öffnen.
  2. Diese Zeile einfügen und ausführen (legt den Arbeitsordner `.claude\worktrees\breakart2` auf dem neuen Zweig `wip/CM2-BREAKART2` von `main` an und lädt hoch; der Upload erhöht die Version selbst von 2 auf 3, nichts von Hand ändern):
     `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add -b wip/CM2-BREAKART2 .claude\worktrees\breakart2 main; cd .claude\worktrees\breakart2; lune run tools/art/art.luau build Props/BreakCampfire`
  3. Im Chat schreiben: „PC-41 hochgeladen“ (bei einem Fehler die letzte Fehlermeldung dazu).
- Prüfen: im Ordner `.claude/worktrees/breakart2` (Zweig `wip/CM2-BREAKART2`) steht in `assets/art/source/Props/BreakCampfire/asset.json` `"version": 3` mit einem `uploadedAt` nach 2026-12-05T09:00Z, und `git status` zeigt `assets/art/rbxm/Props/BreakCampfire.rbxm` geändert.
- Blockiert: CM2-BREAKART2 (L1, danach L2 und L3)
- Danach: CM2-BREAKART2: der Reviewer committet `.rbxm` und `upload`-Block auf `wip/CM2-BREAKART2` (`art.luau verify` 0 pending, 0 failed) und pusht; dann L2 (MODEL_INTEGRATION-Zeile) und L3 (Studio-Schritt 45); Merge in `main` mit dem nächsten Merge, sobald L3 grün ist (Launch order Punkt 3, „art“)
- WIP-Branch: wip/CM2-BREAKART2 (legt Schritt 2 an, von `main`)
- Seit: 2026-12-04, planner

