# CM2-RC10 — Release before the ad

Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
`main` after the merge chain is a tested release SHA, handed to the owner as PC-31, ready to publish by Sun 2026-12-06 ~10:00 CET. Only the owner publishes.

## Source of truth
Backlog CM2-RC10 (a)-(f), Launch order item 3; DECISION_LOG 2026-12-05 entries (rollback base, freeze, SHOPAPPEAL, ROBUXID, SAVETOLERANT); base chat 2026-12-05: start when the chain merges (Sun 12:00 = latest cut); RELEASE_CHECKLIST B6b, C.

## Implementer tier
Tier: S. Reason: Studio runs and docs only; a FAIL gets its own fix task.

## Skill checks
- Never claim a Studio result not run; copy `SUMMARY` lines verbatim. Studio writes the live DataStores (B2): test saves only.

## Scope of the cut (expected on `main`)
Schema 33 (REBIRTH); SAVETOLERANT (`unknownHeld`, unknown top-level fields kept); SEASON2 with `GameConfig.MarketSeason.WinterEnabled = false` (Winter never live); SHOPAPPEAL-a/-b/-c + SHOPART15; ROBUXID (28 live, 0 ComingSoon); EVENTROBUX, V2-SPT; GAMEPAD; G9d-b, 32/33b; DECORECON-b; PRICES; RECEIPTCAP; TUT5; POLISH Part 1. Not in it: UISTYLEAUDIT, SEASON2-c2, `later` rows.

## Steps (agents)
1. **Cut.** Release SHA = `origin/main` HEAD after the `wip/CM2-RC10-FINAL` merge (its Studio target PASS). Verify on that SHA: `BusinessState.SCHEMA_VERSION == 33`, `WinterEnabled == false`, `git status --short src tests assets/art default.project.json` empty, `lune run tools/check.luau` green, `rojo build default.project.json` + `lune run tools/art/art.luau verify <file>` "0 pending, 0 failed", `lune run tools/ui/ui_assets.luau check` ok.
2. **Studio (playtester), real Rojo sync of the SHA:** smoke; `full`; `soak` (10 min); PC-20 check (a1); no-placeholder check (b): step 92b PASS with "34 decor ids" and the Decor shop lists no Winter item. **Reuse:** a full run of `wip/CM2-RC10-FINAL` counts when `git diff --stat <that head> <SHA> -- src tests assets/art default.project.json` is empty; smoke and soak always run on the SHA. Step 37 NPC_WALK with one snap and 3/3 solo PASS (`only {"37"}`) is the known flake, not a FAIL. Any other FAIL: report to the orchestrator; fixed forward by a fix task (never a force-push, never lowering the schema, never reverting REBIRTH or SAVETOLERANT); not green by 09:00 CET → the base chat decides.
3. **Docs (implementer):** RELEASE_CHECKLIST: B6b gets an "RC10" block replacing the RC8 paragraph as the active one (SHA, the `SUMMARY` lines, art/ui counts, schema 33, rollback note below), "Stand" header names RC10; PROGRESS entry "CM2-RC10" = the changelog: tasks in RC10 (list above, with merge SHAs from the backlog) and tasks after the ad; short player-facing notes (5 bullets, English, for the owner's update post, not in game): new special and event trees, decor shop and badges, checkout stations, rebirth, gamepad support. Backlog header and "Für dich am PC" name the SHA. No version constant in code (the Roblox version number comes from the publish, step 7 of B6b).
4. **PC-31:** the orchestrator asks the `planner` to file "PC-31 RC10 veröffentlichen" (German) from "Owner steps" below, with the SHA; the residual list is linked, not copied.
5. **SHOPART17B (7 pictures):** landed (cut, owner upload, `generate` committed, Studio shop look) before step 3 ends → in the SHA. Later → art-only re-check before the publish: diff from the SHA only `src/shared/UiAssets.lua`, `assets/ui/` and docs; `lune run tools/check.luau`, `ui_assets.luau check`, Studio smoke + the 7 shop cards; the new commit becomes the release SHA (RELEASE_CHECKLIST and PC-31 updated). Not ready before the publish → ships in the first update.

## Owner steps (content of PC-31)
1. Before: Studio closed and reopened on place 92354134900807; B6b steps 1-4 (`git status`, docs-only diff vs the SHA, `rojo serve default.project.json`, edit-mode checks).
   - Note (planner 2026-12-06): at `21e4582c` `art.luau verify` reads `159 integrated, 20 pending, 0 failed`; the 20 are the Winter models awaiting PC-51/52/53 (harmless while `WinterEnabled` is false). This replaces "0 pending" in step 1 (Cut) above and B6b step 2 for RC10 (RELEASE_CHECKLIST B6b "RC10"); any other pending or failed = stop.
2. Publish (edit mode, File → Publish to Roblox, **"Restart servers for updates"**) before Sun 17:00 CET; note the version number.
3. Right after: the 7 Creator Hub prices (RC10 (c) / RELEASE_CHECKLIST C): Starter Kit 49, Pinecone 19, Sleigh 79, Cabin 199, Village 499, Mountain 699, Cash Rush 9; Hot Cider 5 unchanged.
4. B6b step 6 (join, save, rejoin, F9 clean, `StudioTestHook` nil).
5. Live checks before 21:00 CET: RC10 (c) items (1), (2), (3), (6), (6b), (8) phone, (9) VIP 5 Robux; the residual list `docs/archive/BACKLOG_OPEN_2026-12-05_RC10LIVE.md`; plus:
   - a. Two clients: buy the Event Decor Pack (29) on account A → account B sees the "<name> got ..." toast; A's crate +3 of each of the 5 candle decor; leave and rejoin twice: counts unchanged (receipt replay grants nothing); F9 no receipt error.
   - b. One premium decor purchase (cheapest); one purchase dialog cancelled → nothing granted.
   - c. Optional (199): one event tree; it is placed on the lot with its model (no fallback tree) and sells. Skipped = risk accepted; FAIL hotfix: that product `ready = false` (ids kept).
   - d. PC at 1920x1080 with a real controller: GAMEPAD items of the residual line (R2 place, L1/R1 rotate, B back, D-pad at the Lot Manager edge, hint positions).
   - e. No Winter goods or Winter decor anywhere; Advent normal; no rebirth possible below HQ 4.
   - f. Phone: tutorial on a new account ≤ 3:00 and the goal card shows after it (PC-12, TUT5); no offer pop-up more than once per 4 min.
6. Answer "RC10 live passt" or name what fails; a FAIL becomes a fix task or the named switch-off hotfix.

## Rollback base
RC10 (schema 33) is the rollback base: never publish an older version over it (RECEIPTCAP clamp, schema refusal); roll forward only. From the publish to Thu 2026-12-10 09:00 CET no schema bump, only optional save fields (nil = default); during the ad only hotfixes, cut from the RC10 SHA if `main` already holds later merges; no server restart without need.

## Acceptance
RC10 (a), (a1), (b), (d) with evidence in PROGRESS; PC-31 filed. (c) and (e) are owner-side.

## Out of scope
Publishing, Hub changes, UISTYLEAUDIT (after RC10, not blocking), code changes.
