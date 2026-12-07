# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-04 to 2026-12-05 (CM2-EVENTROBUX committed to CM2-32/33b merged with G9d-b, 14 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md) (CM2-SAVETOLERANT Amendment 2).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).
Entries of 2026-12-05 and 2026-12-04 from the CM2-RECEIPTCAP/DECORECON-b era and older (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD to the CM2-GAMEPAD merge (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD (12-05 review) and older (16 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md)
Entries of 2026-12-05 from the 32/33b merge into REBIRTH, SHOPAPPEAL-a, the RC10 batch, G9d-b, FULLFIX, ROBUXID, EVENTROBUX-m, SPT-MERGE and SAVETOLERANT (14 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-05_REBIRTH-move.md](archive/PROGRESS_2026-12-05_to_2026-12-05_REBIRTH-move.md)
Archived 2026-12-04 to 2026-12-05 (SEASON2-a, PLACEBAR-CLOSE, DECORECON-a, SLIM run 19, CM2-50 and older of that window): [archive/PROGRESS_2026-12-04_to_2026-12-05_RC10-window.md](archive/PROGRESS_2026-12-04_to_2026-12-05_RC10-window.md).
Entries of 2026-12-05 (CM2-SHOPAPPEAL-a to CM2-SAVETOLERANT Amendment 2, 12 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-05_SHOPAPPEAL-b-A3move.md](archive/PROGRESS_2026-12-05_to_2026-12-05_SHOPAPPEAL-b-A3move.md)
Entries of 2026-12-05 (CM2-SEASON2-m2 to CM2-SHOPART15 Phase B, 18 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-05_SEASON2-merge-move.md](archive/PROGRESS_2026-12-05_to_2026-12-05_SEASON2-merge-move.md)
Entries of 2026-12-05 to 2026-12-06 (CM2-POLISH Amendment 2 to CM2-SHOPART17B partial cut, 13 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-06_POLISHA3-move.md](archive/PROGRESS_2026-12-05_to_2026-12-06_POLISHA3-move.md).
Entries of 2026-12-05 and 2026-12-06 from CM2-109PARK to CM2-RC10-FIX4 merged (9 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-06_UPLOADWIRE-move.md](archive/PROGRESS_2026-12-05_to_2026-12-06_UPLOADWIRE-move.md)
Entries of 2026-12-06 (CM2-RC10 release cut to CM2-HOTFIX1-A Amendment 2, 7 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-06_to_2026-12-06_UPDATE2LIVE-move.md](archive/PROGRESS_2026-12-06_to_2026-12-06_UPDATE2LIVE-move.md)

## 2026-12-06 CM2-RUNNERDECOR playtest runner skips decor footprints (reviewer, tier S, no plan)
- Test tooling only, nothing under `src/`: `freeSlot` (Base.lua) skips slots where the new `RunPlaytest.decorBlocks` (Stocking.layoutInput + Stocking.check on a decor-only lot) is true; new headless test in `Playtest_Test.lua`.
- `lune run tools/check.luau --fix`: CHECK PASS stylua=ok selene=ok tests=1875/1875 rojo=ok.
- Studio (playtester, place 92354134900807, Rojo synced, save "Playtest A" with 23 decor placements): smoke `steps=13 pass=13 fail=0 skip=0 result=PASS`; 07 PLACE, 41 CHECKOUT_MANUAL and 13 LOAD PASS; no console errors; save restored (hq 3, lot 6, park 4, cash 31478).
- Not run: the full run. Backlog 54n ticked, index row 6a removed, queue note updated.

## 2026-12-06 Update 3 live from 45e821e1 (CM2-TREEICONS, CM2-BOOSTHUD; reviewer/docs, facts relayed by the base chat, not checked by engineering)
- Owner published update 3 on 2026-12-06 in the evening from `main` 45e821e1 and confirmed verbatim "Ja, veröffentlicht" (relayed by the base chat).
- Owner look-checks stay open in "Studio-Test ausstehend" (Update 3 owner look-checks): Cash Rush chip, supplier tree pictures, the 5 Robux trees; queue line now says "live, owner look-checks open".
- Docs only; no check run, no Studio run.

## 2026-12-06 CM2-HOTFIX2 walk into HQ 3 and HQ 4, no fling on HQ rebuild (reviewer)
- Cause: HQ 3/4 `Collider_Body` was one solid box over the hut; replaced by hollow wall colliders with a 4-wide door gap (Blender 5.2.2 rebuild, report.json equal to baseline except colliders, normalized from existing raw.rbxm, no upload; MESHCHECK ok both). Amendment 1: `HqClearance` + `clearHqForCharacters` in `applyHQVisual` (solids non-colliding 0.5 s, a blocked player is moved to the exit point, `HqCleared` attribute).
- `lune run tools/check.luau --fix`: CHECK PASS tests=1866/1866 (baseline 1861 + 5 HqClearance); `art_pipeline`: 25 run, 25 passed (H1, H2 new; H1 fails on HEAD's rbxm); release build + `art.luau verify`: 159 integrated, 20 pending, 0 failed.
- Studio (playtester, place 92354134900807, Rojo synced): H1 HQ 4 in/out PASS (prompt 11.70 < 14), H2 HQ 3 PASS (11.48), H3 HQ 2 PASS, H4 HQ 1 PASS, H5 drop 4 to 3 inside PASS; A1 desk 2 to 3 PASS (same character, Health 100), A2 3 to 4 PASS, A3 side-wall line PASS (HqCleared 0 to 1, at exit, facing HQ), A4 real BuyHQ PASS (cash -28,000, HQ 3), A5 return panel never shown PASS. Save restored, no errors. Smoke 07/41/13 fail: pre-existing runner decor issue (CM2-RUNNERDECOR).
- Not run: triggering the prompt UI by real input; owner look-checks (inside view HQ 3/4, live upgrade 2 to 3). Door leaf drawn closed, players pass through it; follow-up CM2-HQDOOR (mesh upload).
- Own decisions (minor): literal collider numbers; `HqCleared` on the Player; at most one move per rebuild.

## 2026-12-06 Update 2 live from 774ee063 (CM2-ART22; reviewer/docs, facts relayed by the base chat, not checked by engineering)
- Owner "Ja, veröffentlicht" ~18:50 CET 2026-12-06: update 2 (main 774ee063, merge 18922cbb: HOTFIX1-A Amendment 3, HOTFIX1-B, ART22 wiring) is live.
- Live check not done yet; the "Update 2 live check residual" stays open for tomorrow: VIP window with art on the phone, lot picker Pick/Start on the big green button, day tiles by state, Welcome-back and Come-back-tomorrow wood buttons.
- CM2-UISTYLEAUDIT is tomorrow (2026-12-07) with the owner's Studio time.
- Docs only; no check run, no Studio run.

## 2026-12-06 Update 2 merged to main; hotfix 1 published (reviewer/docs; merge 18922cbb of `wip/CM2-UPDATE2` f225b2c7; not published)
- Merge: main 6fa877f5 + CM2-HOTFIX1-A Amendment 3 (cba35a79) + CM2-ART22 wiring (965a2981). Checks on the merge: CHECK PASS tests=1856/1856, ui_assets check ok (167), release build + art verify 159 integrated, 20 pending, 0 failed; `git status --short src tests assets/art default.project.json` empty.
- Hotfix 1 published by the owner ~18:06 CET from `dea5a1c2` code (owner "hab jetzt", relayed; the games-API "updated" time is no publish proof, Team Create autosaves on Rojo sync). Live check: owner "Nein, alles gut" (relayed), no findings; buttons, tabs, netting, HQ click and VIP on the phone not confirmed one by one (residual in the queue).
- Studio (hidden, f225b2c7): smoke 13/13; H7 PASS (after delivery other cars' KitText 0, label BG reads 1 like a never-dimmed label; the plan's "0.04" assumed unskinned labels); day tiles 56x56 by state incl. today after dailySet; Welcome-back Let's go!/Open saves/OK on art_btn_big_wood; VIP portrait 64 px art_vip_portrait (values only); runner 102/102r 15/15; console clean.
- Not run (live check, by eye): VIP window opening (needs input), lot picker Pick/Start (not reachable hidden), day-tile and button look.
- Ticked CM2-HOTFIX1-A, CM2-HOTFIX1-B, CM2-ART22; index rows removed; "Update 2 live check residual" added.

## 2026-12-06 CM2-ART22 wiring: PC-58 uploads, big buttons, day tiles, VIP window art (reviewer, tier S, `wip/CM2-ART22-WIRE`)
- uploads.json +9 entries only (matches the 9 PC-58 keys); `generate` -> UiAssets.lua; 9 ART_NAMES (158 -> 167).
- `btn_go` -> `art_btn_big_green` (all users are primary green actions: Pick, both Start, active tab, VIP "Let him shop"); new kind "wood" (gold fallback) on ReturnPanel and Advent OK; day tiles by state, square, uniform slice scale; VIP portrait icon 64 px.
- `lune run tools/check.luau`: CHECK PASS stylua/selene/rojo ok, tests=1855/1855; ui_assets check ok (167).
- Studio: deferred (hidden check next, combined update 2); queued in "Studio-Test ausstehend".

## 2026-12-06 CM2-HOTFIX1-A/-B merged to main (reviewer; merge a4e51f40, not published)
- `main` e5ad6698 + `wip/CM2-HOTFIX1` 04d5edcd (HOTFIX1-A ce48447e, HOTFIX1-B ab08b7fe). `lune run tools/check.luau`: CHECK PASS stylua/selene/rojo ok, tests=1851/1851; release art verify 159 integrated, 20 pending, 0 failed; src, tests, assets/art and default.project.json clean after the check.
- Studio on b3b24568/986158c0/04d5edcd: smoke 13/13 (x2). A: H1-H5 PASS (left-click and short right-click place in break area, decor and Cocoa Machine; right-drag does not place; Enter works; red spot refused; HQ group placement not checked, no valid spot on the test save), H6 PASS (glow, arrow, label "#N · Deliver here!", HUD line), H7 FAIL (other cars' labels stay dimmed, KitText.TextTransparency 0.55, after delivery; cosmetic, Amendment 3 in progress), H8 partial (no stray bar on "Reward ready!").
- B: runner 102/102r 15/15 PASS; VIP window shows one prompt and all buttons; "Let him shop" opened the purchase dialog (cancelled, nothing bought); "Send away" at once. Not run: B buttons, Lot Manager tabs, electric netting: owner's live check (also the HQ group).
- Status: CM2-HOTFIX1-A open (Amendment 3, second publish); CM2-HOTFIX1-B code merged. Merge is not a publish; the owner publishes.

## 2026-12-06 CM2-ART22 Batches 22 and 23 cut (implementer/reviewer, tier S; PC-58 upload pending)
- 9 pieces cut by `tools/ui/cut_raw.py` from `festive_buttons_cards.png` (btn_big_green/wood, 4 day tiles) and `shopper_bag_goodbye.png` (3 VIP icons); manifest only adds 9 entries, 186 existing PNGs byte-identical; PNGs checked: transparent, no text.
- Known: `day_tile_today` bow and `day_tile_big` gift sit in the top edge band, so they stretch with width (54j).
- `lune run tools/check.luau`: CHECK PASS stylua/selene/rojo ok, tests=1841/1841; ui_assets check ok (158).
- Upload (PC-58), `generate` and wiring still open. Studio: not run (art only, no code change).

## 2026-12-06 Update 1 live; CM2-HOTFIX1 planned (planner, docs only)
- Update 1 is live: the owner published `main` 1ae16bc4 at 2026-12-06T15:34:45Z (games-API "updated"; the place version number was not readable by the base chat). Facts relayed by the base chat, not checked by engineering.
- Owner live findings on update 1 and scope additions 1-6 (base chat) → final split: CM2-HOTFIX1-A (backlog 54i, index 0a, first; plan `docs/plans/CM2-HOTFIX1-A.md`, tier M: click/right-click to place in layout mode, target-car marker while carrying, goal-card bar) and CM2-HOTFIX1-B (54k, 0a2; plan `docs/plans/CM2-HOTFIX1-B.md`: button art and Lot Manager tabs decided, VIP window and electric-netting orientation tier L, to `planner-high`). Batches 22 (big buttons, daily tiles) and 23 (VIP icons; prompts fixed by the base chat) in `docs/art/OWNER_UI_PROMPTS.md`; cut/upload/wire → CM2-ART22 (54j, 0b, owner art gate). No code or Studio run in this entry.


## 2026-12-06 CM2-TREEICONS code on wip (reviewer)
- Implemented on `wip/CM2-TREEICONS` @ 3ce643e8 (pushed, not merged): `UiTheme.SpeciesIcons` gives all 21 species an own icon (5 Robux trees -> `art_product_*` PendingArt, 12 -> `art_tree_<n>` PendingArt, tree glyph fallback); two optional cut rows for `icon_sheet_24/25.png`; LotStatsView_Test expectation `treehollyberry` (Amendment 1).
- `lune run tools/check.luau --fix`: CHECK PASS stylua/selene/rojo ok, tests=1857/1857 (main baseline 1856 + 1; plan said +2, but `tests/tools/ui_assets.luau` is not run by check.luau, accepted).
- `lune run tests/tools/ui_assets.luau`: 9/9; ui_assets check ok (167), no PNG/manifest/UiAssets change.
- Batch 24/25 prompts in `docs/art/OWNER_UI_PROMPTS.md` match PC-59 verbatim. Studio: deferred (batch), not run. Waiting for PC-59 (sheets, then cut, ART_NAMES +12, upload).

## 2026-12-06 CM2-HOTFIX3 group pop-up and daily group check (reviewer)
- Daily 2x membership now via GetGroupsAsync (same-session join works); community pop-up: body clear of the close button, hidden under mode bars, per-code error texts; dailyGroupJoined text updated. Files per plan; main.server.lua and UiTheme.lua diffs hold only HOTFIX3 changes.
- `lune run tools/check.luau`: CHECK PASS stylua/selene/rojo ok, tests=1866/1866 (plan 1861 + 5 from the uncommitted HOTFIX2 HqClearance suite in the shared tree).
- Studio (playtester, place 92354134900807, Rojo synced): step 67 PASS; H1 non-member PASS (NotInGroup, no Cash Rush); H2 member PASS (claim ok, 0 to 1800, repeat and request-id replay give AlreadyClaimed); H3 PASS (error text, Body/Close no overlap at 602x721); H4 PASS (hidden with stocking bar and in tutorial). Console clean.
- Smoke 8 PASS, 3 FAIL, 2 SKIP (07 PLACE, 41 CHECKOUT_MANUAL "TooClose", 13 LOAD follow-on): pre-existing runner issue, `freeSlot` ignores decor footprints that `Stocking.check` counts; filed as CM2-RUNNERDECOR.
- Not run: owner look-checks at 1564x730 and the 666x374 phone emulator, and a live check with a real same-session group join (queued in "Studio-Test ausstehend").


## 2026-12-06 Hotfix 2+3 live (reviewer/docs, docs only)
- `main` 39c2141b (contains 8b1bcd4e CM2-HOTFIX3 and 39c2141b CM2-HOTFIX2) published by the owner on 2026-12-06 evening; owner confirmed "Ja, veröffentlicht" via the base chat.
- Live checks still open: door HQ 3/4 (door leaf still looks closed, follow-up CM2-HQDOOR); upgrade 2 to 3 from the desk without a fall; the community pop-up on PC and phone; a real group join giving the daily 2x.
- Backlog (54m, 54o, look-check bullets) and `docs/BACKLOG_INDEX.md` (row 6b, queue line) marked live. No code change, checks not run (docs only). Studio: not run.

## 2026-12-06 Update 3 on main 139ad466: CM2-TREEICONS and CM2-BOOSTHUD (reviewer/docs)
- `wip/CM2-UPDATE3` 139ad466 = `main` d649eb83 + merge of CM2-TREEICONS (head 056c126c) + merge of CM2-BOOSTHUD (6337e121) + a plan note; fast-forwarded to `main`, not published (owner publishes).
- Headless: `lune run tools/check.luau --fix` CHECK PASS tests=1874/1874 (rerun in the docs commit); ui_assets tests 9/9, `ui_assets check` ok 179, `art.luau verify` 159/20/0.
- Studio (playtester, place 92354134900807, checkout 139ad466, Rojo synced, 602x721): smoke 8/3/2, the 2 fails are steps 07 PLACE and 41 CHECKOUT_MANUAL with the known decor TooClose (CM2-RUNNERDECOR), 13 LOAD follows; not counted.
- TREEICONS PASS: Supplier shows 16 normal species at hqLevel 4 with the right `art_tree_*` id, no glyph fallback, Douglas/Fraser/Noble/BlueSpruce unchanged. The 5 Robux trees use `art_product_*` through the same path; not seen in the real Supplier (test save owns none).
- BOOSTHUD PASS: step 114 CashRushLeft 65→60→0; `BoostChip_CashX2` "x2 Cash" 01:05→00:53, per second, hides within 0.8 s at 0; no chip for permanent passes; no overlap at 602x721 (chip (466,53)-(594,77)). Console: no [ChristmasMarket2] errors.
- Not run: the chip and Supplier pictures at >= 720 px and on the "CM2 Phone 666x374" emulator, the 5 Robux trees in the real Supplier (owner look-checks, queued in "Studio-Test ausstehend"). 54l and 54q ticked, PC-59 moved to Erledigt, index row 0a removed.

## 2026-12-06 CM2-HQDOOR Phase A: HQ 3 and HQ 4 door leaf stands open (reviewer)
- `wip/CM2-HQDOOR` 60c414b6 (from `main` 6ded3f96, pushed, not merged): leaf of AlpineHut and MountainChalet turned 90 degrees inward at the hinge jamb (new `K.mark` / `K.turn_since` in the kit); `.rbxm` and `asset.json` unchanged (version 4), `src/` untouched. Phase B (upload) = PC-60.
- Modeler: REPORTCHECK ok for both (colliders, attachments, size, bbox, triangles, MeshPart names equal to baseline; negative test caught a change); SalesTent rebuilt with the new kit identical.
- Reviewer reran: `lune run tools/check.luau` CHECK PASS tests=1875/1875; `art_pipeline` 25/25 (H1, H2 PASS); modeler `art.luau verify` 159/20/0.
- Look: door renders (`*_door.png`) pass for both, room visible through the doorway, leaf with wreath at the jamb. Rulings: Chalet wreath 0.12 into the Entrance x+-1 band is visual only (no collider), accepted; Hut hatch counter 0.06 through the leaf edge is close-up only, accepted.
- Follow-up for the owner: the row `K.mark()` / `K.turn_since(index, pivot, degrees, offset)` in `.claude/skills/cm2-modeling/SKILL.md` kit table is still missing (edit denied to agents).
- Studio: not run (Phase B after PC-60; MESHCHECK and the playtest H1, H2, H5 follow).

## 2026-12-06 CM2-HQDOOR Phase B: HQ 3 and HQ 4 open-door models uploaded, v5, merged to main (reviewer/docs, facts relayed by the base chat)
- `wip/CM2-HQDOOR` 8ac149f2 (d4ee3d89 art v5: AlpineHut 111890471046107, MountainChalet 119078508564907; merge of origin/main), fast-forwarded to `main`; only art files and docs, `src/` untouched. PC-60 done, plan 54p ticked, index row 6b removed.
- Headless: check PASS 1875/1875; `art_pipeline` 25/25 (H1, H2); `art.luau verify` 159/20/0. MESHCHECK ok for both: 9 and 10 colliders, 5 attachments, 15 visuals match; only the door palette geometry changed, other MeshIds are new with identical geometry.
- Studio (place 92354134900807, code 8ac149f2): ArtVersion 5, Door and Wreath ids AssetFetchStatus Success; smoke `steps=13 pass=13 fail=0 skip=0 result=PASS`; colliders equal main (9 and 10), 0 visual parts with CanCollide true; HOTFIX2 H1-H4 walk in and out at L4, L3, L2, L1 PASS (computer reachable from inside 11.70 and 11.48 < 14, opens), H5 PASS; A1/A2 at the desk no move, HP 100; A3 HqCleared +1, player at the exit point; no task errors; save restored.
- Not run: the open-door look in game (world screenshots render black); queued as an owner look-check in "Studio-Test ausstehend".

## 2026-12-07 CM2-HQDOOR live (reviewer/docs, docs only)
- `main` 12688f7e (HQ 3 and HQ 4 open-door models v5, plan 54p) published by the owner; confirmed 2026-12-06/07 with "Ja, veröffentlicht", relayed by the base chat.
- Still open: the owner look-check of the open door at HQ 3/4 in game (queued in "Studio-Test ausstehend"). No code change, checks not run (docs only). Studio: not run.
- Filed in the same commit by the planner: the five owner features of 2026-12-07 (backlog 54r-54x, index rows 0a-0g `wip-only`, PC-61 for 3 gamepasses after the owner's OK; ids stay 0). Reviewed for consistency (spec, log, backlog, index; EventVip window UTC 1797091200-1797109200 = Sat 2026-12-12 17:00-22:00 CET).

## 2026-12-07 CM2-HOTFIX4 staff vanish after re-entering a save (reviewer, tier L)
- Fix: new `StaffPlotGate` (a staff plot is released only after the plot rebuild of this session, `syncPlotWorld` marks it, `clearPlotVisuals` clears it); `StaffNpcService` replaces a lost avatar (dead, fallen or destroyed; `Staff.LostDropStuds` 25, `LostRadiusStuds` 150, `RespawnSeconds` 5). No schema change, no saved field. Plan `docs/plans/CM2-HOTFIX4.md`.
- Check: `lune run tools/check.luau --fix` CHECK PASS stylua ok, selene ok, tests 1884/1884 (1875 + 9, as planned), rojo ok.
- Studio (place 92354134900807, Rojo synced): P0 cause capture skipped (Rojo crash risk). P1 smoke `SUMMARY mode=smoke steps=14 pass=14 fail=0`, step 115 `STAFF_REENTER | rejoin ok, switch ok, 3 staff back, lost +0`. P2 manual stop/start rejoin PASS: Cashier and LotWorker back within 0.5 s, health 100, still there after 8 s, save records intact; no StaffAvatarLost or other errors.
- Save state: "Playtest A" restored except its review rating (4.3 to 4.1, no hook); the "Playtest Staff" save is deleted.
- Implementer own decisions accepted as minor (rule 3): an `elseif` for the lost-avatar branch, test harness helpers, the Y/d detail format, the role set comparison, `-- CM2-HOTFIX4` tags, and a cleanup step that re-plays "Playtest A" inside pcall after a failure (no-op on the normal path; test tooling only).
