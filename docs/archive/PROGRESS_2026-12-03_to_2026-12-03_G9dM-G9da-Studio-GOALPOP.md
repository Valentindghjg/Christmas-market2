# Progress archive 2026-12-03 (entries CM2-G9d Part M, CM2-G9d-a Studio PASS, CM2-GOALPOP)

## 2026-12-03 CM2-G9d Part M Four HQ 2 tree species, art lane (tier MODEL, quality A, plan `docs/plans/CM2-G9d.md`; code in the commit titled "(CM2-G9d-M)")
- Status: built and uploaded by the owner (PC-33 done 2026-12-03, 12 asset ids and 12 normalized rbxm committed in 1c78561; `art.luau verify` 111 integrated, 0 pending, 0 failed). Original note: upload pending, no rbxm built, `Trees/<new>/<size>` not yet in the art library.
- BalsamFir, NorwaySpruce, EasternWhitePine, ConcolorFir x Small/Medium/Large: sources, `model.blend`, previews; 8 new `NeedleLush*` palette keys; MODEL_INTEGRATION path list. Original geometry from the shared `tree_common.py`, no Toolbox assets.
- Documented deviations (tree_common.py comments): Pine notch 0.80 and snow 0.42 (plan 0.66/0.30 broke the snow into shards), Concolor Small 7 star points for the 800-triangle cap. Caveat: Norway Spruce reads close to Douglas Fir.
- Review fix: a trailing comment on the Pine entry had swallowed `trunk_top`, `accent` and `seed` (KeyError on rebuild); moved the comment, Pine Small rebuilt in Blender (506 triangles).
- Checks (worktree, rebased on main 3ea53d8): `CHECK PASS stylua=ok selene=ok tests=1373/1373 rojo=ok`; art_pipeline 22/22. Studio: not run (no code or world change; capture BLOCKED).

## 2026-12-03 CM2-G9d-a Studio PASS, ticked (reviewer; Amendment 2 test fix, tier S)
- Step 99 failed first with `BayChanged`: `placeOne` sent the hard-coded species DouglasFir for a BalsamFir bay, so the server refusal was correct; test fixed to place with `speciesId = "BalsamFir"` and to restore the customer pause state (plan Amendment 2, B1-B4). No `src/` change.
- Check: `CHECK PASS stylua=ok selene=ok tests=1408/1408 rojo=ok`.
- Studio (playtester, Studio 3818a02b, after PC-33 upload `1c78561`): `runPlaytest smoke only 99` steps=14 pass=14 fail=0 PASS (HQ 1 refused with 4 pricing entries, HQ 2 order $90 with 8 entries, placed as art); step 64 TREE_ART PASS (26 art kinds, fallback ok; the `MissingArtAsset Trees/FrostcrownFir/Small` console line is intended, step 64 (e)). Supplier tab: HQ 1 4 cards, HQ 2 8 cards, probe 0 clipped of 180, screenshot ScreenCapture_G9dA_Supplier_HQ2.
- Observation, no task: the first supplier-tab read 1.5 s after opening at HQ 2 showed 4 cards (stale render); a reopen after 3 s showed 8.
- Not run: Land tab HQ 2 line and placement title "Placing White Pine" (moved to the RC10 live checks). Ticked G9d-a (27b); PC-33 erledigt; G9d-c now ready; index row removed.

## 2026-12-03 CM2-GOALPOP Goal card pops once per new goal, "!" on the Quests tile (tier M, plan `docs/plans/CM2-GOALPOP.md` + Amendment; lane 2 worktree; code in the commit titled "(CM2-GOALPOP)")
- New pure `GoalPop` (banner keys, 6 s timer, seen set), `UiKit.railAlert` badge, `QuestPanel` goal keys and `questbadge` hook, `UiController` card slide, timer and toast gate; decisions R1-R6 in DECISION_LOG. No save, remote or server diff.
- Check (reviewer, worktree): `CHECK PASS stylua=ok selene=ok tests=1406/1406 rojo=ok`; `ui_scan` 0 hits.
- Studio: deferred (batch), queued in "Studio-Test ausstehend" (plan steps 1-5 incl. the amendment's `pop.key` check, 20x open/close one `AlertBadge`, badge corner; phone in RC10 check (8)).
- Own decision of the implementer (behavioural, accepted by the planner's amendment): `ladderGoal` is set before `questPanel.render` in `refreshSummary`. Private names: placeAlert, key, sticky, isBadge.
