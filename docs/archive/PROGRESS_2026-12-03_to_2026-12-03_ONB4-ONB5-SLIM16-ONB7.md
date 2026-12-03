## 2026-12-03 CM2-ONB4 Next goal in the HUD (tier L, plan `docs/plans/CM2-ONB4.md` incl. Amendments 1 and 2; code `fac51a8`)
- Implemented: `GoalLadder` (pure) + `GameConfig.Goals` (8 goals, goal 1 = 2 trees $150), `Goal.Claim {step}` (validated `InvalidGoal`/`UnexpectedField`, shared company limiter, requestId replay `DuplicateRequest`, `GoalStale`/`GoalNotReady`/`GoalsDone`, cash once, history `GoalReward`), optional `onboarding.goalStep` filled on load without pay (no schema bump), goal card with bar in `layout.toast`, `hudGoal*` keys en/de, Studio hook `goalcard` (added to the UiKit hook allow-list, a needed one-line extra; reviewer: accepted).
- Review: server-authoritative claim inside the company critical section, client sends only `step`; fail-closed validate; normalize pays nothing; no literal colours or sizes in `src/client`.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1161/1161 rojo=ok; `ui_scan` 0 hits.
- Studio (playtester): hold run step 90 + smoke 14/14 (goal 1 after 53 s; `goalcard "settle"` visible, "Add a parking spot", bar, fill 0, blockers clear; desktop probe 0); full run 92/92 fail=0 (1371 s, step 90 200 s). Not run: card screenshot (BLOCKED, capture timeout), phone 844x390 probe (BLOCKED, PC-14); both queued in "Studio-Test ausstehend".
- Docs: GAME_DESIGN Quests line, TEST_PLAN step 90, DECISION_LOG R1-R5, backlog ticked, index row removed (ONB5 now ready).

## 2026-12-03 CM2-ONB5 Return hooks (tier M, client only, plan `docs/plans/CM2-ONB5.md`; code `4deccf5`)
- Implemented: pure `ReturnHooks` (welcome and session lines), `ReturnPanel` (QuestPanel style, modal claim), `ReturnHooks.client` (welcome once per session on a returning save, Roblox-menu and Saves-button session card, notification opt-in after `FirstSaleAt`), 16 keys en/de, `GameConfig.ReturnHooks`, Studio hook `returnhooks`.
- Review: no server, remote, schema or save change; only `Company.GetSummary` is called, ONB4's `goal` summary is read only; `ExperienceNotificationService` calls in `pcall`; modal released on every hide; own decisions minor.
- Checks (reviewer rerun): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=1171/1171 rojo=ok (10 new tests); `ui_scan` 0 hits (implementer).
- Studio: deferred (batch); playtest 1-5 and the phone probe (PC-14) queued in "Studio-Test ausstehend". Not run.
- Docs: GAME_DESIGN, TEST_PLAN, DECISION_LOG R1-R5, backlog ticked, index row removed (ONB7 now ready), PC-32 filed (notification string and Open Cloud key; sending is a later task).

## 2026-12-03 CM2-SLIM run 16 (tier S, docs only; plan `docs/plans/CM2-SLIM.md` Amendment 1 step 1)
Due: many `feat`/`fix` commits since run 15 (`0d22dc2`) and `docs/CLAUDE_BACKLOG.md` at 79.9 KB. Dead-code finds skipped (release crunch, owner).
| File | Before | After |
|---|---|---|
| `docs/CLAUDE_BACKLOG.md` | 79,908 B | 69,963 B |
| `docs/DECISION_LOG.md` | 71,275 B | unchanged (under 80 KB; no non-owner entry older than the window) |
| `docs/PROGRESS.md` | 17,344 B | this entry added |
| `CLAUDE.md` | 8,062 B | unchanged |
Moved verbatim to `docs/archive/BACKLOG_DONE_2026-12-03_SLIM16.md` (findable by ID, `grep -rn <ID> docs/`): header lines "Für dich am PC" and "Next run" (shortened, the pick order stays in the index and "Launch order" item 1), launch item 0e order text, the CM2-NET1 acceptance list (a)-(h) (task done), and the original Studio-queue entries now grouped: SKINRETRY and desktop-batch paragraphs, PLACEICONS/ADVTILE/ADVART/NOLAYOUT detail, the phone-only entries (UIHALF, LMSTYLE-0/a/b/c, PCMENU P2, LMFIX L2, UICENTER U2, PLACEBAR), DECO2a/2b/2c/4a/4b/4c look checks. All open queue items, PC-24, 28, 12, 14, 1, 29, 20, 32 and the reserved PC-31, and the 64 `[ ] **` rows (= index rows) are intact. No dead files or code removed; follow-up tasks: none.

## 2026-12-03 CM2-ONB7 Other players visible (tier M, plan `docs/plans/CM2-ONB7.md`; code `fd94b3d`)
- Lot signs show "HQ level N" (updates on progression change); fifth board `Board_Village` on the square lists this server's top 5 lots by lifetime revenue plus "You", published every 10 s from `publishVillage` (no DataStore, no remote, no save field; `Village` outside `Leaderboards.Keys`).
- Check: `CHECK PASS stylua=ok selene=ok tests=1176/1176 rojo=ok`; ui_scan 0.
- Outside the plan (accepted): `MapLayout.COUNTS[BOARD]` 4 to 5 and the two MapLayout budget tests (map 587/275660/1860, world 683/290900/2028; caps unchanged).
- Studio (playtester, desktop): smoke `SUMMARY mode=smoke steps=16 pass=16`; step 63 PASS; 63b PASS ("2 village rows; LbVillageValue 147394 = row value; sign levels shown"); desktop UI probe 0.
- Studio not run: screenshots BLOCKED (capture timeout); phone 844x390 probe waits for PC-14; both queued in "Studio-Test ausstehend".
- Docs: GAME_DESIGN, TECHNICAL_ARCHITECTURE, TEST_PLAN lines, DECISION_LOG R1-R4, backlog ticked, index row removed.

