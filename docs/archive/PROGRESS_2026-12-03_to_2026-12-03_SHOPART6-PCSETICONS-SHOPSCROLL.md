# Progress archive 2026-12-03 (entries CM2-SHOPART6 and CM2-PCSETICONS, CM2-SHOPSCROLL)

## 2026-12-03 CM2-SHOPART6 and CM2-PCSETICONS (tier S, no plan, backlog entries; lane 2 worktree; commits titled "(CM2-SHOPART6)" and "(CM2-PCSETICONS)")
- SHOPART6: `cut_raw.py` cut sheet 6 (4x3) into 12 `art_*` PNGs (same alpha thresholds as sheets 4/5, glow removed, no halo; looked at the cuts and sheet: pack motifs pinecone, sleigh, cabin, village, mountain read as growing; boost_rested shows nightcap on a cushion); `manifest.json` and `Pipeline.luau` ART_NAMES also carry the 2 sheet-7 pieces. `ui_assets.luau check` ok (150 pieces); `generate` not run, `UiAssets.lua` unchanged.
- PCSETICONS: `UiTheme.ComputerMenu.art` for the 5 Settings tiles plus `artFallback` (Find players `art_team_1`, Sound `art_icon_radio`); `computerTileArt` skips a missing piece or id 0; 1 new test.
- Check (reviewer, worktree, rebased on the GOALPOP chain): `CHECK PASS stylua=ok selene=ok tests=1407/1407 rojo=ok`; `ui_scan` 0 hits.
- Upload pending owner (the permission check refuses agent uploads); neither task ticked: SHOPART6 (b) and PCSETICONS (b) need upload and `generate`. Studio: deferred (batch), queued in "Studio-Test ausstehend"; index rows 3 and 8 now `owner`.
- Own decisions of the implementer (accepted, minor): the two fallback keys and the id 0 handling.

## 2026-12-03 CM2-SHOPSCROLL Shop as one scrolling list (tier M, plan `docs/plans/CM2-SHOPSCROLL.md`; lane 2 worktree; code in the commit titled "(CM2-SHOPSCROLL)")
- `ShopView` gains `sections`, `activeSection`, `jumpTarget` and 3 Layout keys; `ShopPanel` builds `Header_<id>` and `Grid_<id>` per section, tab buttons jump (tween 0.25 s, instant on calm or reduced motion), one `CanvasPosition` listener lights the section in view, `restoreScroll` keeps the position over a re-render. `ShopConfig`, `src/server`, `Localization` untouched (diff empty); no new remote.
- Check (reviewer, worktree, rebased on the PCSETICONS chain): `CHECK PASS stylua=ok selene=ok tests=1410/1410 rojo=ok` (1407 + 3); `ui_scan` 0 hits.
- Studio: deferred (batch), queued in "Studio-Test ausstehend" (plan steps 1-7; replaces SHOPVIS steps 1-5; covers SHOPART6 (d) once uploaded).
- Own decisions of the implementer (accepted, minor): private helpers setScroll, cancelJump, insetTop; sections built once; applyGrid resets the header text size.
- Reviewer note: a refetch rebuilds the rows in one Lua step, so the canvas never collapses between layout passes and the listener is not expected to clear `pinned`; if it does, only the highlight follows the scroll position instead of the tapped tab (queued check in step 3).

