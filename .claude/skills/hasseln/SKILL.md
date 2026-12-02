---
name: hasseln
description: Works through the whole Christmas Market 2 backlog in one go - task after task through the cm2-task pipeline, without waiting for replies, until everything in scope is done, the owner says stop, or nothing workable is left. Invoke it when the user says "durcharbeiten", "arbeite durch", "mach weiter", "weiter", "hustle", "hasseln", "alles abarbeiten" or types /hasseln. On any blocker it secures the work, records a machine-readable "Für den Owner am PC" entry and has the planner refresh the backlog.
model: claude-sonnet-5-5
effort: high
argument-hint: "[scope: empty = whole backlog | milestone like P1 | task IDs | a number of tasks]"
---

# hasseln: work through the backlog (formerly cm2-run)

Owner decision 2026-11-22 (DECISION_LOG). This chat orchestrates on Sonnet 5.5; every step runs in the agent named by `cm2-task`, on that agent's own model.
First check the model the system prompt names. If it is not Sonnet 5.5, the switch was not applied: stay on the current model and continue (this skill sets the effort to high).

Scope: $ARGUMENTS

- Empty: every open task in `docs/CLAUDE_BACKLOG.md`, then the gap check (step 6).
- A milestone (`P1` … `P5`), a list of task IDs, or a number N (the next N ready tasks): only those. No gap check outside the scope.

## Rules for the whole run
- The main chat writes nothing itself (CLAUDE.md): the `planner` writes the backlog and plans, the `reviewer` commits. Start agents with `subagent_type`, `description` and `prompt` only; never pass `model` or `effort`.
- **One fresh session per task** (owner decision 2026-11-30, usage): this chat is only the dispatcher. It runs each task in a new session with a fresh context window (step 3), one code task at a time (plus the art lane below), never in a worktree. It starts no other sessions than the task session and the art-lane session.
- **Parallel art lane** (owner decision 2026-11-30, speed): besides the one code-task session, at most **one** extra session may run a ready task whose tier is MODEL at the same time (same checkout, `use_worktree` false). It may only touch `assets/art/**`, its own `docs/plans/<ID>.md` and its own PROGRESS/backlog/index lines; it needs no Studio (models are checked by `verify` and renders). Both sessions stage only their own files by path (never `git add -A` or `.`), re-read shared docs right before each edit, and on a rejected push `git pull --rebase` then push (never force). The dispatcher picks the art task the same way as step 2 (first ready MODEL row) and tracks both sessions; a MODEL task that needs code or world wiring waits for the code lane.
- **Usage cap:** before starting each task, call `mcp__ccd_session_mgmt__get_usage`. If "Weekly · all models" is at 75 % or more, start nothing new and end the run (step 7, reason "Wochenlimit"), unless the owner lifted the cap in this chat.
- Every commit is pushed right away by whoever commits (owner decision 2026-11-22). Never force-push, merge branches on the remote, publish, or create or enable paid products. A failed push is a blocker (step 5, kind `zugriff`).
- Never commit `.mcp.json`, secrets or `build.rbxlx`, and never touch uncommitted changes the owner made. If `git status` shows foreign changes in files a task needs, treat that as a blocker (step 5).
- Do not stop between tasks, at milestone gates or after reports. Do not call `wrap_up` until a stop condition in step 7 is met; end the turn only to wait for a task session (step 3).
- Keep the chat lean: pass file paths and short reports between agents, not file contents. After each task, write at most two lines to the user (task, verdict, commit SHA). The task list (`update_plan`) shows the run: one item per task, plus "Backlog aktualisieren" and "Abschlussbericht".

## 1. Start
1. `git status` and `git log --oneline -5`. Note foreign uncommitted changes and leave them alone.
2. Read the section **"Für den Owner am PC"** at the top of `docs/CLAUDE_BACKLOG.md`. For each entry, check whether the owner has resolved it (the entry's `Prüfen` field says how, e.g. the Studio MCP answers `list_roblox_studios`, the Rojo plugin is connected, a decision is in DECISION_LOG). Collect what is resolved and what is still open.
3. If any entry is resolved, or the backlog has no launch order yet (section "Launch order"), start `planner` once: "Refresh `docs/CLAUDE_BACKLOG.md` for a hasseln: mark these PC entries resolved and move them to `Erledigt` with the date: <list>; put their follow-up tasks first in the launch order; [if missing] write the launch order section for the 2026-11-29 / 2026-12-06 target as planned under 'Launch replanning'; update `docs/BACKLOG_INDEX.md` to match. Change only docs." Then start `reviewer` with "Docs-only change by the planner for hasseln: check it and commit it." These two steps are the only planning outside a task.

## 2. Pick the next task
**First: is CM2-SLIM due?** Check the due rules in the section "Recurring task: CM2-SLIM" of `docs/CLAUDE_BACKLOG.md` (owner decision 2026-11-24). If it is due, the next task is `CM2-SLIM` (step 3), before anything else. It counts as a normal task.

**Read the index, not the backlog** (CM2-BLIDX, owner decision 2026-11-27, usage): read `docs/BACKLOG_INDEX.md` and take the first row (column `#`) that meets all of these; then read only that task's entry with `grep -n "<ID>" docs/CLAUDE_BACKLOG.md` (the matching line and its indented sub-lines).
- In scope, and its status is `ready` or `deps` (never `wip`, `parallel`, `readings`, `owner` or `later` while an earlier row qualifies; `later` rows only after every Gate C row is done or skipped).
- Every task in its Depends column is done (has no index row).
- Its PC column is empty or names a resolved "Für den Owner am PC" entry, and it does not need the owner (an owner decision, publication, paid products, Robux or the owner's account). Skip such tasks silently and take the next one.
- It has not been blocked in this run already.
If the index is missing, or its rows and the backlog's open tasks differ (the count check in the CM2-SLIM due rules), the backlog wins: start `planner` to fix the index (docs only), `reviewer` commits, then pick again. If no task qualifies, go to step 6.

## 3. Run the task
**In a fresh session** (owner decision 2026-11-30, usage). Load `mcp__ccd_session__start_session` (ToolSearch) if needed and start one session: `initiation` "user_asked" (the owner asked for task sessions by invoking hasseln), `context` "fresh", `use_worktree` false, `model` the app's Sonnet id, title "<ID> <short title>", prompt: "Run task <ID> of Christmas Market 2 with the skill `cm2-task` (.claude/skills/cm2-task/SKILL.md) in this checkout, exactly as it says, including the additions in .claude/skills/hasseln/SKILL.md step 3. Do not start further sessions (the dispatcher alone starts the task session and the art-lane session). End with `wrap_up`; your final message is one line: `<ID> COMMITTED <sha>` or `<ID> BLOCKED <reason>` or `<ID> RE-PLAN <reason>`." Then end your turn without `wrap_up`; the app wakes you with a `<side-sessions-event>` when that session ends its turn. Check its result in git (`git log -1`, backlog tick), never only its note; then step 4, then step 2. If the session waits on the owner, record a blocker (step 5) instead of answering for the owner. If the app refuses to start a session (for example on a turn another session's note started), run the task inline as below for this one task.

**Watchdog (owner decision 2026-12-02, after two stalls the same day).** The wake-up note can get lost: twice on 2026-12-02 a session or agent finished while the dispatcher kept waiting for hours. So never end a turn that waits on a task session, an art-lane session or a background agent without a watchdog:
- Right after starting (or messaging) a task or art-lane session, and before ending the turn, start one Bash call with `run_in_background: true` that exits on the first of these: a new commit on `HEAD` whose subject contains `(<ID>)` (poll `git log -1 --format=%s` every 60 s), or 20 minutes. Example: `start=$(git rev-parse HEAD); for i in $(seq 1 20); do sleep 60; s=$(git log -1 --format=%s); [ "$(git rev-parse HEAD)" != "$start" ] && echo "$s" | grep -q "(<ID>)" && { echo "COMMIT $s"; exit 0; }; done; echo TIMEOUT`.
- When the watchdog or the session note arrives (whichever is first), check the state yourself: `git log -3`, the backlog tick, and `mcp__ccd_session_mgmt__list_sessions` (`isRunning` of the task session). Then:
  - the task's commit series is done (code commit and the docs/tick commit) and the session is not running: go on with step 4 and step 2, even without a note;
  - the session is still running: start a new watchdog and end the turn again;
  - the session is not running and nothing is committed: send it one message ("Du bist stehen geblieben. Prüf den Stand und mach mit cm2-task weiter, bis COMMITTED, BLOCKED oder RE-PLAN.") and start a new watchdog. If the same session stalls twice, treat the task as blocked (step 4).
- The same rule holds inside a task session for its own agents: a notification "is waiting on its own background work" or any wait for an agent gets a background `sleep 600; echo CHECK` watchdog. When it fires, look at the agent's files and `git status`; if its work is done, ask it for its final report with `SendMessage` (or go on to the next step from the files); never wait more than one watchdog round without checking.

Inline fallback, and what the task session does: invoke the skill `cm2-task` with the task ID and follow it step by step (planner, implementer tier or modeler, playtester, reviewer). Its own rules apply, with these additions:
- A Studio playtest that cannot run (Studio closed, MCP or Rojo plugin not connected): try once to reconnect (`list_roblox_studios`, then the playtester again). If it still fails, the playtest counts as BLOCKED; the reviewer still reviews and commits, and the missing Studio checks become a blocker entry (step 5, kind `studio`). The task itself is not counted as blocked.
- After the reviewer reports COMMITTED, check with `git log -1` that the commit exists and that the backlog item is ticked or has a dated status line. If the reviewer did not tick it, have it do that in the same commit series.

## 4. Count failures
- The same task returns "RE-PLAN NEEDED" twice, or the implementer asks the same question twice, or an agent fails twice the same way: the task is **blocked**. Go to step 5, then step 2.
- Three tasks blocked in a row (without a COMMITTED in between): stop the run (step 7, reason "drei Blocker in Folge").
- A milestone's last task is done: write one short milestone line to the user and go on.

## 5. Secure and record a blocker
A blocker is anything the run cannot fix itself after one obvious attempt: a missing tool, no access to Studio, Rojo, the network or an API, a check that fails for outside reasons, foreign changes in needed files, or a question only the owner can answer.
1. **Secure the work.** Start `reviewer`: "Task <ID> stopped because of <reason>. Run the checks. If they and the review pass, commit to `main` as usual and say what is still missing. If not, commit the current state to a new branch `wip/<ID>` (create it from the current `HEAD`, commit, push it, switch back to `main`), so `main` stays clean. Report the branch and SHA." Nothing unfinished may stay uncommitted, and unfinished code never lands on `main`.
2. **Record it.** Start `planner`: "Add a blocker to `docs/CLAUDE_BACKLOG.md` for hasseln: <ID>, <reason>, <what was tried>, <WIP branch or commit>. Write it in the section 'Für den Owner am PC' in the exact format of that section, create the follow-up task with goal, dependencies and verifiable acceptance criteria, and place it in the launch order right after the owner fixes it, with its row in `docs/BACKLOG_INDEX.md`. Change only docs." Then `reviewer`: "Docs-only change by the planner: check and commit."
3. Continue with step 2. Tasks that need the same missing thing are skipped from now on.

## 6. Nothing ready
- Scope empty (whole backlog): start `planner`: "Gap check for hasseln: compare the implementation and the verified results with `docs/PRODUCT_SPEC.md`, the milestone gates in `docs/CLAUDE_BACKLOG.md` and `docs/TEST_PLAN.md`. Add follow-up tasks only for gaps you can trace to one of these three documents (name the section), with goal, dependencies and verifiable acceptance criteria. Report NONE if there is no such gap. Change only docs." If tasks were added: `reviewer` commits them, then step 2. If NONE: step 7.
- Narrow scope: step 7.

## 7. End the run
The run ends only when: everything in scope is done and verified; the owner says stop; three blockers in a row; or every remaining in-scope task is blocked or waits for the owner.
0. **Run the Studio queue.** If "Studio-Test ausstehend" in `docs/CLAUDE_BACKLOG.md` lists tasks and Studio is available, start `playtester` with all their plan paths (a batch run, skill `cm2-task` step 3), as the run's one full run (`mode = "full"`, owner decision 2026-11-26), handle failures as that step says, and have the `reviewer` record and commit the result. Nothing deferred may stay untested when Studio could run it.
1. **Refresh the backlog** unless everything is done. Start `planner`: "Refresh the whole `docs/CLAUDE_BACKLOG.md` after a hasseln, assuming the owner will resolve every open 'Für den Owner am PC' entry before the next run: tick what is done, update status lines, fix dependencies, put the follow-up tasks of the PC entries first in the launch order, make every PC entry complete in the section's format, and rebuild `docs/BACKLOG_INDEX.md` from it. Change only docs." Then `reviewer` commits it.
2. **Report** in German, in the "Reporting format for planner review" from CLAUDE.md, with this at the very top:
   - **Für dich am PC:** each open entry as ID, what to do in numbered steps, and what it unblocks. Say "nichts" if there is none.
   - Then: tasks done (ID, commit SHA, agents used), tasks blocked (ID, reason, WIP branch), tasks skipped because they need the owner, and why the run ended.
   - Last: "Danach `/hasseln` (oder „weiter“): er prüft zuerst die PC-Einträge und macht dort weiter."
3. Only now call `wrap_up`, then the closing message.

## Format of "Für den Owner am PC"
The section stays at the top of `docs/CLAUDE_BACKLOG.md`, directly under the title. The planner writes every entry in exactly this shape, so a person can follow it and the next run can parse it:

```
### PC-<n> <short title>
- Status: offen | erledigt <YYYY-MM-DD>
- Art: studio | rojo | zugriff | tool | entscheidung | fremde-aenderung | sonstiges
- Problem: <what blocked the run, one sentence>
- Deine Schritte:
  1. <concrete step on the PC>
  2. <...>
- Prüfen: <how the next run checks that it is resolved>
- Blockiert: <task IDs>
- Danach: <follow-up task ID, which runs first in the next hasseln>
- WIP-Branch: <wip/<ID> @ <sha> | none>
- Seit: <YYYY-MM-DD>, hasseln
```

Resolved entries move to a sub-section `#### Erledigt` at the end of that section.
