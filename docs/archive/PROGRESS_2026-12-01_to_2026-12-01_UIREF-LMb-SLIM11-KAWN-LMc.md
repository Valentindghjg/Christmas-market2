# Progress log archive (2026-12-01)

## 2026-12-01 CM2-UIREF-LMb Tree Supplier centre (tier M, plan `docs/plans/CM2-UIREF-LMb.md`, commit `40da77e`)
- Done: four typed layout functions in `UiTheme` (centre, list, size row, order column) replace the old supplier panel/row layouts; `SupplierTab` rewritten: suggested-order band with one big add button, a card per species (rarity) with a size row each (tree picture, price, stock, demand arrow, -/qty/+/MAX), "Your order" column (bottom bar below 600 px, hidden in the sell view), refresh pill and "i" card for the details. Requests, cart limits and validation unchanged. Deviation: no title row (the tile names it). The text diet of (e) is split off as CM2-UIREF-LMc (planner split, `DEFERRED` stays); stacked fallback = bottom bar for pages under 600 px.
- Checks: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=984/984 rojo=ok (-6 old supplier layout tests, +4 new). Reviewer fixed the stale `CartInfo` comment in `tests/studio/Playtest/Steps/Supplier.lua`; own decisions (test turned into the size-line test, `cartLinesMore` exempt from the dangling-edge test, TextScaled add button with size constraint, list width from `clipPadding`) were minor.
- Studio (playtester, instance 230fae60, three attempts, nothing saved or published): stale-script byte check PASS, smoke 13/13 PASS (twice), runner step 70 SUPPLIER_CART PASS (cart $133 in 4 records, replay and priced payload refused, sell-back +14), `probe ""` before the manager opened 0 problems (checked 11). Plan steps 1-4 BLOCKED in all attempts: the Lot Manager could not be opened (key E did not trigger `ComputerPrompt`, `StudioUiHook` has no computer-open action); queued in "Studio-Test ausstehend", filed CM2-UIOPEN (S) first and CM2-UIREF-LMc (S).
- Console in every run: `[UiSkins] 54 of 54 skin pieces failed after 3 attempts, flat look: ... TimedOut` (asset-load timeout, flat look; not from this task, recheck when the network is stable); no [ChristmasMarket2] errors.

## 2026-12-01 CM2-SLIM run 11 (tier S, standing plan `docs/plans/CM2-SLIM.md`)
- Due: 9 feat/fix commits since `80cfbf1`; backlog 117 KB and decision log 92 KB over 80 KB; PROGRESS 23 KB over its cap. Moved unchanged: 10 ticked backlog entries (SPAWNc, PLAQUE, UIREF-LM, UIREF-LMb, RADIO2, HQART0..HQART4 and HQART1) to `docs/archive/BACKLOG_DONE_2026-12-01_SLIM11.md`, one line per task ID left; PROGRESS entries UIREF-LM, HQART4, HQART3, HQART2, HQART1 to `docs/archive/PROGRESS_2026-12-01_to_2026-12-01_UIREF-LM-HQART4-HQART3-HQART2-HQART1.md`.
- Removals with grep evidence: none (no file or code deleted). Plans: none archived; every remaining plan is open, in the Studio queue, referenced from `src`/`tests` (CM2-49, CM2-MUSIC, CM2-ONB1, CM2-KID2) or the sub-plan of the open CM2-VIBE4 line (`plans/CM2-VIBE4*.md`).
- Decision log: not shrunk. Every remaining entry is an owner entry or a run-day entry (rule of "decision-log archive window"); no entry is clearly superseded, so none moved.
- Backlog still over 80 KB (105.6 KB): the rest is open tasks and the open "Studio-Test ausstehend" queue; only the planner can cut those.
- Before/after (bytes): CLAUDE.md 8062 / 8062; CLAUDE_BACKLOG.md 117272 / 105600; DECISION_LOG.md 92249 / 92249; PROGRESS.md 23351 / 9946 with this entry. Agent read per task (CLAUDE.md + backlog + last 60 KB of decision log): about 186 KB / about 175 KB. Largest text files outside the archive: CLAUDE_BACKLOG 105.6 KB, UiKit.lua 105.3 KB, DECISION_LOG 92.2 KB, UiTheme_Test.lua 77.7 KB, WorldService.lua 62.0 KB. Lines: src 46784, tests 36802, docs 24494 (unchanged except docs).
- Follow-up tasks: none new. Studio: not needed (docs only).

## 2026-12-01 CM2-KAWN `K.awning` slope (tier S, no plan, backlog entry)
- Done: `K.awning` stripes now turn by +tilt, so the front (-Y) edge drops as the docstring says (`tools/art/kit/cm2_kit.py`, one line plus comment). No model uses `K.awning` (only a comment in AlpineHut build.py); nothing rebuilt or uploaded.
- Evidence (reviewer): throwaway Blender 5.2 script built one `K.awning(4, 2, (0,0,3), stripes=1)`: front edge Z 2.38, back edge Z 3.0 (front lower, PASS). `lune run tools/check.luau` CHECK PASS tests=984/984; `tests/tools/art_pipeline.luau` PASS 22/22 (implementer).
- Studio: not needed (tools only).

## 2026-12-01 CM2-UIREF-LMc Supplier texts (tier S, no plan, backlog entry)
- Done: nine Supplier keys shortened in en and de (`Localization.lua`), format arguments kept in order; `DEFERRED` in `Localization_Test` is empty and the word-limit check passes. Kid-meaning check (reviewer): dropped details (receiving-first order of sell-back, "one kind per bay", "Ankunft" in the preparing line) do not change what a child must do.
- Checks: `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=984/984 rojo=ok.
- Studio: deferred (batch): fit on 844x390 and 667x317 waits for CM2-UIOPEN, queued in "Studio-Test ausstehend".

