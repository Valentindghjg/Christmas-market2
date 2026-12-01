# Progress log archive (2026-12-01)

## 2026-12-01 CM2-13D desk setup in all four HQ tiers (art lane; no `src` change)
- `hq_common.py`: drawer desk (pedestal, 3 drawer fronts, side and modesty panels), `computer(body_key)`, new `chair`, `stool`, `desk_props` (mouse, mug, 2 papers, lamp with `LightWarm` shade, potted mini tree). Hut and Chalet get a monitor at cx -1.2 / -1.5. Pavilion garland 0.8 / 0.4, Chalet balcony garland 0.75 / 0.38 with baubles every 5. `asset.json` version 3; maxTriangles Tent 3200, Hut 4000.
- Kit (`CM2_KIT_OK`): SalesTent 2702 tris / 10 MP, TimberPavilion 3834 / 10, AlpineHut 3718 / 10, MountainChalet 3890 / 10. Over-budget fallbacks not needed.
- `report.json`: sizes unchanged (19.83 x 10.02 x 13.74, 23.64 x 12.85 x 17.64, 27.82 x 16.0 x 19.86, 31.22 x 20.0 x 23.3); colliders, `Entrance`, `Radio` unchanged. `Computer` read from the `.rbxm` (Roblox local x, y, z): Tent 1.20, 3.60, 4.30; Pavilion 1.50, 3.80, 5.90; Hut 1.20, 4.40, 4.70; Chalet 1.50, 3.20, 5.70.
- Keep-clear box (vertex scan of each `model.blend`): only the desk-edge keyboard (0.025 stud, unchanged geometry) and drawer fronts (0.005 stud) touch its back edge; nothing else.
- Upload + normalize (`art.luau build`): SalesTent 99669276531345, TimberPavilion 111428160750379, AlpineHut 72789109181817, MountainChalet 75032823939869. Previews copied to `assets/art/previews/Buildings/`.
- Checks: `art.luau verify release.rbxlx` 67 integrated, 0 pending, 0 failed (67 before); `tests/tools/art_pipeline.luau` 22/22 PASS. Render rounds: 1 (standard previews plus a cutaway desk render per tier; all checklist items passed in round 1).
- Studio: not run in this lane (reviewer queues the Edit read of `Computer` and HQ steps 21, 58, 59, 66).

## 2026-12-01 CM2-OFFERPOP Rotating Robux offer popup (tier M, `6cd4d38`, plan `docs/plans/CM2-OFFERPOP.md`, Amendment 1)
- Popup every 5 min for 20 s (`ShopConfig.Offer`), pure `OfferRotation` (gate, candidates, rotation, icon), `UiTheme.offerPopupLayout` (drops below a wrapped rail, 780x281), client `OfferPopup.client.lua`; Buy reuses `Shop.Prompt`. No new remote, save, money or product change; strings via keys (`offerFrom` en/de), urgency-word test.
- Checks: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=962/962 rojo=ok (956 + 6, as planned).
- Studio (playtester, place 92354134900807): smoke 13/13 PASS on retry (first run: step 41 CHECKOUT_MANUAL FAIL, queue slots not at rest within 10 s, then Rojo reconnect; treated as flaky). O1-O5 PASS (rotation in ShopConfig order, Close, Modal/Tutorial skip, ShopButton hides popup, Buy -> state `Prompted`). O6 phone 666x374 BLOCKED (device preset, PC-14): queued in "Studio-Test ausstehend".
- Not verified: the Roblox purchase dialog (not visible in the capture; nothing confirmed, no Robux spent). Console: `ContentId rbxassetid://203785492` asset-type warning x6 (pre-existing).
- Also: PROGRESS entries 2026-11-29 to 2026-11-30 archived (log was 23 KB); backlog ticked, index row removed (76 rows = 76 open tasks).

## 2026-12-01 CM2-KID3 Panels and text diet (tier M, plan `docs/plans/CM2-KID3.md`, Amendments 1 and 2)
- Scope cut by the planner: Lot Manager texts go to UIREF-LM, shop/quest/Advent/Event texts to KID3b, save/team/finder/teleport to KID3c (all on the check's `DEFERRED` list). Done: 39 string pairs en/de, `UiKit.setStatusError` (red `ErrorBadge` inside the padding via `UiStyle.badgeSlot`), error toast badge, stocking reason line, word-limit check (toast <= 5, hint <= 6, error <= 8). `git diff --stat src/server` empty.
- Checks: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=965/965 rojo=ok (962 + 1 check + 2 UiStyle cases from Amendment 2). Also updated `stockingRowHint` expectation (CM2-VIBE4f test) for the new text.
- Studio (playtester, final re-run): smoke 13/13 PASS; toast error badge PASS; Advent locked door PASS (badge right edge 534 <= text start 540, full sentence visible), close/reopen PASS; quest success path PASS; T2 "Walk to the bay" PASS; desktop probe 0. Earlier FAILs were wrong test steps (Amendment 1) and the badge overlap (fixed by Amendment 2).
- BLOCKED (queued in "Studio-Test ausstehend"): T4 phone 666x374 (PC-14); quest, event shop and shop error lines, stocking reason line, T2 no-trees half (states not reachable by the test hooks).

## 2026-12-01 CM2-KID3b Shop, quest, Advent and Event panel texts (tier S, no plan, backlog entry)
- Shortened en/de in place: `shopPromptOpen`, `shopLoading` (de), `questsTitle`, `dailyClaim` ("Claim day N"), `dailyGroupJoined`, `adventHint`, `eventTitleAdvent1` (dropped "1st Advent"), `eventHint`, `eventDescCandlelightPack`. KID3b keys removed from `DEFERRED` in `Localization_Test`; `adventHint`, `eventHint`, `shopPromptOpen` added to the hint limit (6 words); new label class (3 words) for `shopCategory*`, `eventTitle*`, `eventItem*` and the panel button/title keys of the four panels.
- Own decision, accepted: `shopName*`/`shopDesc*` exempt via `ALLOW_PREFIXES` (Creator Hub product texts must equal the in-game texts, RELEASE_CHECKLIST part C; ticket allows purchase text via ALLOW with a reason). No server, remote or money change.
- Checks: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=965/965 rojo=ok.
- Studio: deferred (batch); queued in "Studio-Test ausstehend" (four panels at desktop and 666x374, `probe ""` 0, titles, "Claim day N", hints fit).

## 2026-12-01 CM2-KID3c Save, team, finder and teleport texts (tier S, plan `docs/plans/CM2-KID3c.md` after a re-plan)
- Shortened en/de in place: 32 `saveError*` keys (<= 8 words), save picker, delete warning, team, finder and teleport keys; `save`, `team`, `finder`, `teleport` off `DEFERRED` in `Localization_Test` (labels 3 words, hints 6); `plotPicker`/`lotTap` stay deferred to SPAWNb. `PricingView_Test` line 49 follows the new `saveErrorRateLimited`. No server, remote or save change.
- First review found `finderStartHint` lost that the button may start a new save; the plan fixes it: en "Lists your team or starts one.", de "Listet dein Team oder startet eins.".
- Checks: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=965/965 rojo=ok.
- Studio desktop 1564x730 (playtester): smoke 13/13 PASS; finder, save picker, delete confirm, friend code pad fit, `probe ""` 0. BLOCKED: team rows (no co-op save), error lines (no hook), phone 666x374 (PC-14); queued in "Studio-Test ausstehend". KID3b desktop readings (shop, quests, Advent, Event, `probe ""` 0) PASS, entry updated; "Claim day N" not reached. Window title overflow seen there is pre-existing, filed as CM2-PLAQUE.
- Planner docs (commit `715cb55`): CM2-SPAWN split into SPAWNa (L, server, behind `GameConfig.Start.AirJoin = false`) and SPAWNb (M, client), CM2-SAVESTAT filed (L, schema bump); old SPAWN (a)-(f) all covered, the card stat line moved to SAVESTAT. Index 76 rows = 76 open tasks.
- For the owner (run report, SPAWNb plan decisions, neither breaks a recorded owner decision): deleting a save needs only a yes/no confirm (the typed-name check is filled in automatically; PRODUCT_SPEC asks for "confirm"); the lot button says "Pick" (PRODUCT_SPEC "Join flow") while the approved mockup shows "Select".
