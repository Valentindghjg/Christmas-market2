# Progress archive 2026-11-29 to 2026-11-30 (RELEASED, HUDSIGN, CLEAN2, CHECK/BLIDX, SLIM, UIPOLISH Amendment 1, ONB1)

## 2026-11-29 RELEASED; single-place release rule (docs only, planner)
- Released ~01:30 (relayed by Basechat, which acted on the owner's instruction): RC7 `8033c74` (`release.project.json` build, `[ART] 67/0/0`, no test code) published via Open Cloud to place 92354134900807 as versionNumber 320 (HTTP 200). Public for 16+ (Manage audience → "Publish on Roblox"); the under-16 fee (1,000 Robux) was not paid.
- Owner steps left (RELEASE_CHECKLIST B7): delete the API key "CM2 Place Publish" (expires 2026-12-29; local key file already deleted), archive an accidental second private experience (universe 10779671861), upload `assets/marketing/icon_symbol_512.png`, set devices (B5.5).
- New owner rule (DECISION_LOG 2026-11-29 "Released"): exactly one Studio experience; releases are published from it; no release files or worktrees. Procedure: RELEASE_CHECKLIST B6b (fresh `rojo serve default.project.json`, edit-mode checks, Publish to Roblox, live check `StudioTestHook` = nil).
- Finding (code reading at `cacb8f3`, not a live test): test code is inert on live servers as it stands: `ServerStorage.UnitTest` holds only ModuleScripts, required only by the Studio hook; `StudioTestService` loads only under `RunService:IsStudio()` (`main.server.lua:1279-1320`); client hooks are Studio-only. No code change, no new task. Known risk kept: four DataStores are shared by Studio and live (B2).
- Not done here: `docs/TEST_PLAN.md` section 6 first line still says "never from `default.project.json`" (superseded by the DECISION_LOG entry; outside this docs task). Docs changed: DECISION_LOG, RELEASE_CHECKLIST (Stand, A, B1.5, B2, B5.3b, B5.5, B6a, B6b, B7), CLAUDE_BACKLOG (header, Status, Release build, item 0, PC-16 line), this file (archived 5 older entries first). Checks not run (docs only).
- Update 2026-11-29 (relayed by the parallel UI session, owner chat, verified via API): both experiences were set to PRIVATE, the main one (universe 10777859950, version 320 = RC7 `8033c74`) and the accidental duplicate (universe 10779671861); nothing archived or deleted, reversible via Manage audience → Manage access → Public. The game is NOT public now: release paused by the owner. Docs only (RELEASE_CHECKLIST B6a/B7, DECISION_LOG, CLAUDE_BACKLOG); no checks run.
- Update 2026-11-29 (relayed by the parallel UI session, verified via API): LAUNCHED. The owner made the main experience (universe 10777859950) public again himself for 16+; live version 320 = RC7 `8033c74`; the duplicate (universe 10779671861) stays private; new icon and 2 thumbnails are live (B5.3b done). Docs only (RELEASE_CHECKLIST, DECISION_LOG, CLAUDE_BACKLOG); no checks run.

## 2026-11-29 CM2-HUDSIGN (plan `docs/archive/plans/CM2-HUDSIGN.md`, Amendment 1)
- HUD status sign now keeps the normal right margin (frame + snow inside the screen) and rises into the free right part of Roblox's top-bar row (`GuiService.TopbarInset`, re-layout on change); only the sign moves, toast, tutorial bar, dialogs and Lot Manager keep their positions. Reminder cards follow the sign.
- Phone rail test 666x316 changed 78 to 72 / 200 to 194 (the sign sits 6 px further left); all other tests unchanged, 2 tests added.
- Checks: stylua PASS, selene 0 warnings 0 errors, headless 925 run 925 passed, ui_scan 0 hits, rojo build PASS.
- Studio: not run; owner checks visually after the next publish; the rise into the top-bar row is unverified in Studio.

## 2026-11-29 CM2-CLEAN2 Dead code and stale config sweep (tier M, plan `docs/archive/plans/CM2-CLEAN2.md`)
- Removed rows 1-7, none skipped: `UiKit.outlineText`, `Style.StrokeTitle`, `Colors.WoodDark`, `CompanyStateService:setCustomerSequence` and `:getPlacements`, `Employees.BaseCapacity`, 7 Localization keys in en and de (`lotStatus`, `layout`, `unavailable`, `orderComplete`, `bayCapacity`, `sellBack`, `stockingSize`); `docs/UI_STYLE.md` line 17 updated. One change outside the plan: `tests/studio/Cases/UiStyle_Test.lua` lost its `StrokeTitle` assertion (it tested the deleted key). UiSkins fallback kept.
- Checks: stylua PASS, selene 0 warnings 0 errors, headless 925 run 925 passed, ui_scan 0 hits, rojo build PASS, removed-names grep empty.
- Studio: deferred (batch); queued in "Studio-Test ausstehend". Not run.

## 2026-11-29 CM2-CHECK, CM2-BLIDX and Opus-at-medium (tier S, tooling and docs; no plan)
- CM2-CHECK `912bdf1`: `tools/check.luau` + `tools/lib/CheckSummary.luau`, headless test `tests/tools/check.luau` (fake results for the FAIL path); implementer/reviewer rules and plan TEMPLATE "Acceptance" name the command; template repo the same.
- CM2-BLIDX `308ea01`: `docs/BACKLOG_INDEX.md` 5.6 KB, backlog 88 to 56 KB (target 40 KB not met; follow-up note: move "Studio-Test ausstehend" to its own file, planner decision); reviewer rule 5d added; 54 index rows matched the 54 open backlog entries (53 after CHECK was ticked).
- Owner decision: Opus agents and `cm2-plan` at medium effort (DECISION_LOG 2026-11-29), template repo the same.
- Checks (main, with the uncommitted CM2-ONB1 tree present): `lune run tools/check.luau` CHECK PASS stylua=ok selene=ok tests=936/936 rojo=ok; `lune run tests/tools/check.luau` PASS; stylua/selene on tools PASS.
- Studio: not run (tooling and docs only).

## 2026-11-30 CM2-SLIM Repo hygiene run (tier S, standing plan `docs/plans/CM2-SLIM.md`, docs only)
- Due: `DECISION_LOG.md` over 80 KB. "Before" is HEAD `aff8a5c` (committed by another session while this run measured). CM2-ONB1 working-tree files untouched.

| Measure (bytes, or lines) | Before | After |
|---|---|---|
| 10 largest tracked text files, changed ones: DECISION_LOG / CLAUDE_BACKLOG | 93681 / 60709 | 74962 / 60543 |
| 10 largest, unchanged: archive BACKLOG_DONE_11-22..25, archive DECISION_LOG_11-19..23, growth-design full.md | 136778, 114176, 101288 | same |
| 10 largest, unchanged: UiKit.lua, archive BACKLOG_DONE_11-21..25, UiTheme_Test, Localization, WorldService | 95047, 76055, 64915, 62285, 60073 | same |
| MODEL_INTEGRATION.md (budget 30 KB) / PROGRESS.md (20 KB) | 44711 / 20066 | 30717 / 12656 |
| Lines `src` / `tests` / `docs` (both columns: working tree incl. uncommitted CM2-ONB1 files) | 42306 / 35185 / 21443 | 42306 / 35185 / 21521 |
| Read every task: CLAUDE.md + backlog + last 60 KB of the log | 130211 (8062 + 60709 + 61440) | 130045 (8062 + 60543 + 61440) |

- Nothing deleted; text only moved, unchanged and script-checked: 15 non-owner decision entries of 11-27/28 -> `archive/DECISION_LOG_2026-11-27_to_2026-11-28.md`; 42 MODEL_INTEGRATION lines (superseded text, measured values, tables the code holds) -> `archive/MODEL_INTEGRATION_2026-11-30.md`; 5 PROGRESS entries -> `archive/PROGRESS_2026-11-29_to_2026-11-29_CLEAN1-RC6-VIBE2C-VIBE2D-RC7.md`; old backlog header, resolved PC and long BLIDX/CHECK lines -> `archive/BACKLOG_DONE_2026-11-22_to_2026-11-29.md`.
- Dead-file and dead-code scan: nothing to delete (no unused exported or local function found; all 51 of 550 string keys without a literal use are built from prefixes `board`, `decorName`, `eventItem`, `eventDesc`, `shopCategory`, `shopName`; ticked plans left in `docs/plans/` are named by "Studio-Test ausstehend" or the open CM2-VIBE4 line).
- Left over: DECISION_LOG over 60 KB (no owner entry found fully superseded beyond the existing pointers, so none moved); TECHNICAL_ARCHITECTURE over 30 KB (uncommitted CM2-ONB1 edit, skipped). Follow-ups filed: CM2-SPLIT-d, CM2-SLIM11 (index 58 rows = 58 open); CM2-SLIM11 sits with the after-launch tasks, not right after the current one as the plan says, because owner launch items 0f and 0e come ahead of every open item.
- Checks: stylua PASS; selene 0 errors, 0 warnings; headless 936 run, 936 passed (includes the uncommitted CM2-ONB1 tests; no `src`/`tests` file changed by this run); `rojo build` default PASS (output in the scratchpad). Reviewer: `tools/check.luau` CHECK PASS, tests 936/936; archived backlog, PROGRESS, decision and model lines checked against HEAD (only the decision-log pointer and one "above" reference rewritten). Studio: not needed (docs only).

## 2026-11-30 CM2-UIPOLISH Amendment 1 (`aeb7965`) and Studio batch run
- `probe ""` flagged 4 HUD texts that CM2-HUDSIGN raises into the top-bar row on purpose; new `UiTheme.onScreen`, probe-only fix plus 1 test. Checks on `aeb7965` alone: CHECK PASS stylua=ok selene=ok tests=926/926 rojo=ok; with the ONB1 tree 937/937; ui_scan 0.
- Studio (playtester, 1564x730): `probe ""` PASS (checked 40, problems 0, strokeChecked 15), smoke after the fix 13/13; HUD screenshot PARTIAL (values empty, save picker open); 1024x710 and phones BLOCKED (MCP cannot set the viewport). Console: only engine "Asset type does not match requested type" (rbxassetid://203785492) x6.
- Queue, no entry removed (none has evidence for all open steps): CLEAN2 smoke 20/20 steps, step 48 PASS, no UiKit/UiTheme error, but the client Employees tab was not reported opened; TUTHOOK steps 54 and 55 PASS, but they do not check the client target AddRecommended -> OrderTrees.
- VIBE5 steps 21, 56, 64 PASS, road screenshot BLOCKED (FrostcrownFir/Small warning is step 64's expected fallback); RAILSKIN desktop `probe "HudRailUI"` 0 (checked 9), 1024x710/phones BLOCKED.
- BLOCKED, still queued: VIBE1, RC4 residual, MUSIC, UICLIP, SUP, A1, 45, GATEW, 14W, 43, UI1, UI3M, UI3D (device or locale emulation PC-14, quality levels, built place, or no MCP route to PlotPicker).

## 2026-11-30 CM2-ONB1 Onboarding funnel analytics (tier M, `3f6924f`, plan `docs/plans/CM2-ONB1.md`)
- `OnboardingFunnel` logs "Onboarding" 1..9, "FirstSession" and "FirstSessionTime" (AnalyticsService, server only, pcall, once per player and session, never-offered players only); `CompanyMilestones` reports sales and orders; Studio-only `funnelReset`/`funnelLog`. No save, money, inventory or remote change.
- Checks: CHECK PASS stylua=ok selene=ok tests=937/937 rojo=ok (11 ONB1 tests, 1 UIPOLISH); ui_scan 0; `rojo build release.project.json` PASS (output in the scratchpad).
- Studio (playtester, source matched the tree, before the UIPOLISH probe fix): smoke + steps 80, 21, 56, 64, 48, 54, 55 = 20 pass, 0 fail, 0 skip; no full run. Step 80: onboarding 1..9 in order, FirstSession 1; trace lines in order; no "analytics call failed" or "milestone notify failed".
- Not verified: Creator Hub dashboard data (needs a published server and real new players).

