# Decision log and repository sync policy
Updated: 2026-11-19
Archive (CM2-SLIM run 3, 2026-11-27): engineering entries of 2026-11-24..2026-11-25 (CM2-UVF8, 13a/13b, 14, 10a/b/c, SALE1, line 14 timing rule) and two superseded owner entries (Swarve UI pack) moved unchanged to `docs/archive/DECISION_LOG_2026-11-24_to_2026-11-25.md`; they stay binding. Archive (CM2-SLIM3, 2026-11-25): entries of 2026-11-19..2026-11-23 that are not owner entries moved unchanged to `docs/archive/DECISION_LOG_2026-11-19_to_2026-11-23.md`; they stay binding. Grep `docs/archive/DECISION_LOG_*.md` too. Archive (CM2-SLIM run 4, 2026-11-28): engineering entries of 2026-11-26 (SALE2, G12b, 12W, PP, ASSETWARN, 13W, G11) moved unchanged to `docs/archive/DECISION_LOG_2026-11-26.md`; they stay binding. Archive (planner, 2026-11-28): the 2026-11-25 entries "Swarve Studios licence received" and "decision-log archive window" (planner) moved unchanged to `docs/archive/DECISION_LOG_2026-11-25.md`; they stay binding. Archive (planner, 2026-11-28): engineering entries of 2026-11-27 (CM2-SUP, CM2-GATE, CM2-A1, CM2-GATEW, CM2-45) moved unchanged to `docs/archive/DECISION_LOG_2026-11-27.md`; they stay binding. Archive (planner, 2026-11-28 late evening): engineering entries "CM2-10D map dressing art" and "CM2-10I village infrastructure art" moved unchanged to `docs/archive/DECISION_LOG_2026-11-28.md`; they stay binding.

## Standing owner instruction
All **project-relevant outcomes** developed in this chat (decisions, architecture, mechanics, implementation tasks, test findings and material changes) should be committed to `Valentindghjg/Christmas-market2` without requesting routine permission. When a decision changes, update the canonical documents and record what changed here. Avoid copying unrelated conversation, private details, secrets or credentials into the public repository. This policy applies when the assistant is actively working in a conversation with GitHub access; it is **not** autonomous background syncing.

## Approval boundary
Owner explicitly reserved approval for **publication** and **paid actions**. Keep Robux products disabled until approval; do not create/activate products, initiate purchases, or publish on Roblox without explicit consent. Engineering may decide technical details and minor gameplay rules independently.

## 2026-11-19 — product direction (owner)
- Closest practical gameplay to original screenshot reference, but original snowy map.
- First deliver a solid playable core; then expand features.
- Original-like economy, both manual and automatic pricing, truck deliveries with unloading.
- Dynamic demand by price/species/season/reputation.
- Money/reputation/prerequisite progression; no rebirth.
- Customer budgets, preferences, patience; staff automate operations; one-time hiring only, no wages.
- No offline income.
- Both personal plots and collaborative company multiplayer; no initial trading.
- Detailed persistent statistics/history; phone/tablet/PC/console.
- Modern festive UI, German and English, Christmas-only events.
- Optional Robux features conceptually like original; activation requires separate approval.
- GitHub + Rojo; final 3D models provided gradually by owner via Studio or FBX/GLB.
- Assistant authorized to make technical and minor gameplay decisions without further questions.

## 2026-11-21 — launch scope interview (owner)
Recorded in full at the top of [PRODUCT_SPEC.md](PRODUCT_SPEC.md). Previous rule → new rule:
- **Title:** "Christmas Market 2" → the game is called **Christmas Tree Village** (repo name unchanged).
- **Release:** no date → **1st Advent (2026-11-29)** if the owner declares it finished, otherwise 2nd Advent (2026-12-06). Go/no-go on 2026-11-28.
- **Fidelity:** close-to-reference mechanics with partly provisional numbers → **all reference functions and numbers adopted**. Own look, map and names.
- **Language:** DE/EN → **English-only launch** with Roblox auto-translation; language switch later.
- **Checkout:** automatic → **manual player checkout** until a Cashier is hired.
- **Customers and staff:** logical simulation → **visible R15 avatars** (customers in winter clothing, staff in uniform).
- **Multiplayer:** collaborative company with roles → **Solo/Duo/Trio/Quad saves**:
  - unlimited saves per player;
  - the creator owns the save, members may play while the owner is offline;
  - 5-digit invite code;
  - in-server teammate search (cross-server later);
  - one server per save, with a teleport-to-join.
- **Monetization:** disabled until approval → **active Robux shop at launch** with the reference's products and prices; loot boxes in version 2; Roblox group 2× daily rewards.
- **Events:** Christmas-only, undefined → **one event per Advent Sunday** (reference mechanics and themes, own item designs) plus an **Advent calendar** Dec 1–24 (high priority).
- **World and progression:**
  - Day/night: 18 min per game day (12 day + 6 night).
  - Lot expansion extends backwards into the forest.
  - Real tree species.
  - HQ names: Sales Tent → Timber Pavilion → Alpine Hut → Mountain Chalet, plus Elf Workshop ("Coming soon" content).
  - Mountain-village map with a covered bridge and a village square.
  - All four leaderboards, including Robux spent.
  - Licensed Roblox audio and an HQ radio.
  - Staff fatigue as gentle as the reference.
  - 12 players per server.
- **Art:** CC0/primitive placeholders → **all current models removed**. Own palette; Blender for larger models and Parts only for small ones; Opus self-review against owner reference images.
- **Process:** Opus plans (`docs/plans/`), Sonnet implements (`implementer` agent) and playtests (`playtester` agent); see CLAUDE.md.
- **Affected files:** PRODUCT_SPEC.md, GAME_DESIGN.md, TECHNICAL_ARCHITECTURE.md, TEST_PLAN.md, CLAUDE.md, CLAUDE_BACKLOG.md, docs/plans/TEMPLATE.md, docs/art/quality-reference/README.md, .claude/agents/.

## 2026-11-21 - Model routing per task (owner)
- **Previous rule:** Opus plans and reviews in the main session, Sonnet (medium) implements and playtests.
- **New rule:**
  - planner: Opus 5.5 high.
  - Implementer by tier: S Sonnet 5.5 medium, M Sonnet 5.5 high, L Opus 5.5 high.
  - playtester: Sonnet 5.5 medium.
  - reviewer (review and commit): Opus 5.5 medium.
  - modeler (3D models): Opus 5.5 medium.
- **Enforcement:**
  - Model and effort are pinned in `.claude/agents/*.md`.
  - The skill `cm2-task` fixes the step order and forbids model or effort overrides on the Agent call.
  - The planner sets the tier in the plan.
- **Engineering decision:** tier M is Sonnet 5.5 at high effort.
- **Fix:** playtester and modeler no longer have a `tools` allowlist, so they inherit the Roblox Studio MCP tools (`.mcp.json`, server `Roblox_Studio`). `disallowedTools` removes editing from the playtester and agent spawning from both. Before this, the playtester's allowlist excluded the MCP tools.
- **Affected files:**
  - CLAUDE.md, PRODUCT_SPEC.md, docs/plans/TEMPLATE.md
  - .claude/agents/ (planner, implementer, implementer-high, implementer-opus, playtester, reviewer, modeler)
  - .claude/skills/cm2-task/

## 2026-11-21 - Automatic model switch in the chat (owner)
- **Previous rule:** the chat ran on the model chosen in the session.
- **New rule:**
  - Planning in the chat invokes the skill `cm2-plan`, which switches the turn to Opus 5.5 at high effort.
  - Work invokes the skill `cm2-task`, which switches the turn to Sonnet 5.5 at medium effort; the agents then run on their pinned models.
  - Each message is classified again.
- **Mechanism:** the `model` and `effort` fields in the skill frontmatter, which apply for the rest of the turn (Claude Code skills documentation).
- **Limit:** a value excluded through `availableModels`, or not supported in auto mode, is not applied.
- **Affected files:** CLAUDE.md, .claude/skills/cm2-plan/, .claude/skills/cm2-task/.

## 2026-11-21 - Model-switch fallback and routing hooks (owner)
- **Fallback (owner):**
  - If a skill's model switch is not applied, the chat stays on its model at high effort. For this, `cm2-task` now uses effort high.
  - Exception: planning on Sonnet stops (`cm2-plan`) and asks the user to switch to Opus.
  - The planner agent stops with WRONG MODEL if it is not on Opus.
- **Hooks (owner request, engineering design):**
  - The UserPromptSubmit hook injects the routing rule into every message.
  - The PreToolUse hook denies main-chat writes to src/, tests/, assets/ and docs/plans/, so the work has to go through the agents.
  - Hooks cannot set the model or effort (Claude Code hooks documentation). The switch stays in the skills.
- **Affected files:** CLAUDE.md, .claude/settings.json, .claude/hooks/, .claude/skills/cm2-plan/, .claude/skills/cm2-task/, .claude/agents/planner.md.

## 2026-11-22 - Art quality references (owner)
- **Previous rule:** model work waits for 2 good and 2 bad owner images; the look is our own.
- **New rule:**
  - **References:** the owner supplied 6 images (3 liked, 3 disliked).
    - Liked: a softly faceted low-poly tree (target), a simple layered conifer (minimum) and a faceted low-poly character (level for models seen often).
    - Disliked: a noisy shard-leaf tree (too much), a bare blob-on-stick tree (too little) and a realistic leaf-card tree (wrong style).
  - **Quality tiers:** tier A for models seen often or for long (stand and HQ, cars, truck, buildings, trees for sale); tier B for small, distant or rare models.
  - **Reference look:** models follow the reference game's look (how they are built, proportions, arrangement, colour mood), but are never identical; silhouette details, palette values and decoration are our own.
  - **MODEL tasks** are no longer skipped.
- **Engineering decisions:**
  - The images stay local and gitignored, because the repository is public and their licence is unknown. The README describes each image, so it stays binding without the files.
  - The trees for sale count as tier A.
  - Reference-game screenshots for the look are requested as PC-1 (not blocking; until then the text observations apply).
- **Affected files:** PRODUCT_SPEC.md (Art), docs/art/quality-reference/README.md, .gitignore, docs/CLAUDE_BACKLOG.md, .claude/agents/modeler.md, docs/plans/TEMPLATE.md.

## Change procedure
1. Identify impacted documents and code/config.
2. Amend the canonical source (PRODUCT_SPEC for owner decisions, GAME_DESIGN for mechanics, TECHNICAL_ARCHITECTURE for interfaces, TEST_PLAN for verification).
3. Add a dated entry here: previous rule -> new rule, origin (owner/engineering), affected files.
4. Update PROGRESS.md with actual completed work and tests.
5. Commit changes to GitHub; provide the commit link in the conversation.
6. Never claim a commit or verification that did not succeed.

## Reference material
32 screenshots were provided in conversation and packaged separately; image binaries are not yet in GitHub. The repository's screenshot observations are in IMPLEMENTATION_PLAN.md. Do not claim the original assets or source code were acquired.

## 2026-11-19 — owner changes delivery roles (supersedes 3D model ownership)
- Owner is Product Owner and approves publication and paid actions.
- ChatGPT is project planner, lead architect, task author and reviewer.
- Claude Code is the implementation agent responsible for **all** development, including Luau systems, UI, 3D models, map, integration and tests.
- Earlier instruction that the owner supplies final 3D models is **superseded**. Claude Code may generate original Roblox Studio procedural/primitive models and create original assets, without copying proprietary third-party content.
- Execution is not automatic: Claude Code must be launched and given the task brief in an environment with repo access. ChatGPT will review reported commits and test evidence when available.
- Keep publication and paid action approval boundary unchanged.

## 2026-11-22 — owner: hasseln works through the backlog without stopping
- Previous rule: the continuous-execution loop in CLAUDE.md had no dedicated skill; each task was started with `cm2-task`.
- New rule (owner): the skill `hasseln` works through the whole backlog (or a given scope) task by task via `cm2-task` in one session, without pausing at milestones and without pushing. Tasks that need the owner are skipped in favour of the next workable one. Blocked after two failed attempts; the run stops after three blocked tasks in a row. Studio-only gaps are committed as BLOCKED with a follow-up task.
- On any blocker the work is secured (commit to `main` if checks and review pass, otherwise a local `wip/<ID>` branch), and the planner writes a machine-readable entry in "Für den Owner am PC" (top of CLAUDE_BACKLOG.md) with the owner's steps, a check, the blocked tasks and the follow-up task. Whenever a run ends before everything is done, the planner (Opus) refreshes the whole backlog assuming the owner resolves every PC entry; the next run checks those entries first.
- Empty backlog: gap check limited to gaps traceable to PRODUCT_SPEC, the milestone gates or TEST_PLAN; none found ends the run.
- Triggers: `/hasseln`, "durcharbeiten", "mach weiter", "weiter", "hustle" ("hasseln").
- Origin: owner. Files: `.claude/skills/hasseln/SKILL.md`, `.claude/hooks/route-prompt.js`, `CLAUDE.md`, `docs/CLAUDE_BACKLOG.md`.

## 2026-11-22 — owner: token budget for the agent pipeline
- Measured on the real session logs: CM2-G6 (tier S) cost about 6 USD API equivalent; the planner took 3.26 USD of it and wrote a 424-line plan. Agents start at about 13k tokens of context, the main chat at about 92k.
- Previous rule: every agent read all seven documents of "Read before changing code" in full; plans had no length limit; PROGRESS.md held the full history.
- New rule: agents read only the sections a task touches (CLAUDE.md, "Read before changing code"); the planner has a line budget per tier (S 150, M 250, L 400, MODEL 150) and proposes a split when a task does not fit; PROGRESS.md keeps the latest entries and older ones move unchanged to `docs/archive/`.
- Fix: the planner may write `docs/CLAUDE_BACKLOG.md` when `hasseln` or `cm2-plan` asks for a backlog update (it was limited to `docs/plans/`, which blocked the hasseln blocker entries).
- Not in the repository: account plugins unrelated to this project (Unity, small business, legal, design tools and others) fill most of the main chat's 92k starting context; the owner turns them off in the Claude app.
- Origin: owner. Files: CLAUDE.md, .claude/agents/planner.md, docs/PROGRESS.md, docs/archive/.

## 2026-11-22 — owner: push every commit automatically
- Previous rule: commits stayed local; the owner pushed (hasseln question Q7).
- New rule (owner): every commit is pushed to `origin` right away by whoever commits (reviewer, hasseln, main chat), including `wip/<ID>` branches. Never force-push, never merge on the remote, never publish. A failed push is recorded as a blocker.
- Files: CLAUDE.md, .claude/agents/reviewer.md, .claude/skills/hasseln/SKILL.md.

## 2026-11-22 — owner: faster pipeline (minor details, batched Studio runs)
- Measured overnight (10 tasks, about 50 min each): planner 34 %, implementer 33 %, playtester 30 %, reviewer 4 % of the time; about 15 plan-amendment rounds, some only for local names or lint warnings.
- New rule A (owner): implementers decide minor details themselves (local and private names, helper splits, comments, formatting, order of independent edits, lint fixes) when nothing visible to players, other modules, saves or remotes changes, and list them as "Own decisions"; the reviewer rejects anything beyond that.
- New rule B (owner): Studio playtests are batched. Test now for tier L or MODEL, save data, money, inventory, purchases, world geometry or a milestone's last task; otherwise the task is committed after headless checks and review with "Studio: deferred (batch)" and queued in "Studio-Test ausstehend" (CLAUDE_BACKLOG.md); the third queued task triggers a batch run (full repeatable run plus each plan's steps). hasseln runs the queue before a run ends.
- Rejected: fast mode (twice the token price).
- Files: CLAUDE.md, .claude/agents/implementer.md, playtester.md, reviewer.md, .claude/skills/cm2-task/SKILL.md, .claude/skills/hasseln/SKILL.md.

## 2026-11-22 — owner: keep files small
- Found: DECISION_LOG.md 70 KB, CLAUDE_BACKLOG.md 56 KB, PROGRESS.md 44 KB again one night after archiving; plans met the line budget with very long lines (CM2-S1 52 KB); RunPlaytest.lua 2461 lines and SaveSlotService.lua 1803 lines.
- New rules: the reviewer archives PROGRESS.md whenever it passes 20 KB (latest five entries stay); the planner budget is in KB (S 12, M 20, L 30, MODEL 12; an amendment at most 4 KB) instead of lines.
- New task CM2-RF (launch order 9a, after CM2-N1): split RunPlaytest.lua and SaveSlotService.lua without behaviour change.
- Files: .claude/agents/reviewer.md, .claude/agents/planner.md, docs/CLAUDE_BACKLOG.md.

## 2026-11-22 — owner: the modeler builds in Blender
- Previous rule: the modeler built Parts and self-reviewed through Studio screen captures, which fail while the Studio viewport is 1x1 (PC-3).
- New rule (owner): models larger than a few simple blocks are built in Blender 5.2 from a committed Blender Python build script (headless, no imported meshes) and go through the CM2-AP pipeline (export budget check, render previews, upload and normalize when the PC-2 key exists). Self-review compares the rendered previews with docs/art/quality-reference in up to three rounds. Small items and blockout stay Parts.
- Reviewed and not adopted: github.com/kevinbadi/blender-skills (no licence, needs the interactive blender-mcp addon, mainly product camera animations, paid Meshy image-to-3D generation and Poly Haven textures, which conflict with original geometry and the no-texture palette rule).
- Files: .claude/agents/modeler.md.

## 2026-11-22 — owner: cm2-modeling skill and Blender kit
- New project skill `cm2-modeling` (.claude/skills/cm2-modeling/SKILL.md, about 4.5 KB): build-render-compare workflow, kit interface table, style rules and budgets for Blender models. The modeler loads it for every MODEL task.
- New kit `tools/art/kit/cm2_kit.py`: low-poly building blocks (box, cylinder, cone, ball, prism, planks, post, gable roof with snow, snow cap, fir with snow, string lights, wheel, awning, collider, attachment) and `K.run`, which joins one MeshPart per palette colour, checks the tier budget and saves model.blend. Agents use the interface table instead of reading the code (token budget).
- Verified 2026-11-22: the example `tools/art/kit/examples/market_stall.py` builds headless in Blender 5.2 (1392 triangles, 8 MeshParts, tier A), passes `art.luau export` and renders; a first render found an inverted roof and hidden tree snow, both fixed.
- Files: .claude/skills/cm2-modeling/SKILL.md, tools/art/kit/, .claude/agents/modeler.md, CLAUDE.md.

## 2026-11-22 — owner: UI redesign last, before release
- Owner: the UI looks poor (plain frames, layout). It is not redesigned feature by feature. Until shortly before release the UI stays functional in its current style; the visual redesign is the last task before release, so it is done once.
- Rule until then: new screens use only `src/shared/UiTheme.lua` tokens and `src/client/UiKit.lua` builders (no hard-coded colours, fonts or sizes, no image assets), so the redesign is mostly a theme and asset swap.
- Placement (planner): CM2-UI is launch order 22a, after the last Gate B feature task (CM2-43) and before CM2-47 QA, so QA, the release candidate and the Go/No-Go regression run on the new UI. Gate C screens (Analytics, decor catalog, event shops) are built after it in the new style.
- Graphics source (owner to choose before CM2-UI starts): an AI UI generator (for example ForgeGUI), a CC0 set (for example Kenney UI packs) or a bought kit with a written licence for commercial use in Roblox. Fallback if nothing is supplied: a CC0 set. Licence and source go to `assets/third_party/<set>/` and this log (CC0 precedent 2026-11-21).
- Files: docs/PRODUCT_SPEC.md (UI look), docs/CLAUDE_BACKLOG.md (rules for the order, order 22a, owner inputs).

## 2026-11-24 — owner: the reviewer runs on Sonnet
- Owner: the Opus reviewer is too expensive for what it does. The `reviewer` agent now runs on Sonnet 5.5 for every task, including tier L (saves, money, inventory, security). Planner decision: high effort instead of medium, so the diff-against-plan review keeps depth on tier L tasks; still far cheaper than Opus.
- Considered and not chosen: Opus only for tier L (the reviews of CM2-S1 and CM2-G7 found CM2-R5 and CM2-G7a); dropping the reviewer.
- Files: .claude/agents/reviewer.md, CLAUDE.md, .claude/skills/cm2-task/SKILL.md, docs/PRODUCT_SPEC.md.

## 2026-11-24 — owner: the playtester runs on Haiku
- Owner: replace Sonnet with Haiku where it is safe. The `playtester` agent now runs on Haiku 5.5 (no effort setting). It mostly runs the scripted `runPlaytest` and plan steps and reports PASS, FAIL or BLOCKED with evidence. New rule: on a FAIL it quotes the raw console output and does not diagnose; the planner diagnoses failures.
- Kept on Sonnet: implementers S and M (strict Luau, rework through review would cost more), the reviewer (last check before the commit), the orchestrating chat (decides blockers and the next task).
- Revert: if the playtest reports get too thin, set `model: claude-sonnet-5-5` and `effort: medium` in .claude/agents/playtester.md again.
- Files: .claude/agents/playtester.md, CLAUDE.md, .claude/skills/cm2-task/SKILL.md, docs/PRODUCT_SPEC.md, docs/plans/TEMPLATE.md.

- 2026-11-24 owner: UI graphics from the Essential UI Pack (Swarve Studios), superseded by 2026-11-26 "owner: own polished UI, no Swarve pack in the game"; text in `docs/archive/DECISION_LOG_2026-11-24_to_2026-11-25.md`.

## 2026-11-24 — owner: planner by tier
- Owner: the product questions are settled (grill-me interview), so the Opus planner at high effort for every task costs too much. The planner now depends on the task's tier:
  - Tier S runs without a plan. The `implementer` works from the backlog entry (goal and acceptance criteria) and stops at once on the save schema, money, inventory, purchases, remotes or any choice it may not make; then `planner` writes a plan. The reviewer checks the diff against the entry and returns "re-plan needed" on the same triggers.
  - Tier M and MODEL: `planner`, Opus 5.5 at medium effort. If the task turns out to be tier L, it stops with "ESCALATE TIER L" and `planner-high` plans it.
  - Tier L (saves, money, inventory, security, concurrency, bugs of unknown cause): new agent `planner-high`, Opus 5.5 at high effort.
- Source of the tier: an existing plan, else the tier estimate on the backlog line; without one, an unknown-cause bug counts as L and the rest goes to `planner`. Amendments go to the planner of the plan's tier.
- Unchanged: planning with the owner in the chat (`cm2-plan`, Opus high), the implementers, modeler, playtester and reviewer.
- Revert: set `effort: high` in .claude/agents/planner.md and remove the S branch in step 1 of `cm2-task`.
- Files: .claude/agents/planner.md, .claude/agents/planner-high.md, .claude/agents/implementer.md, .claude/agents/playtester.md, .claude/agents/reviewer.md, .claude/skills/cm2-task/SKILL.md, .claude/skills/cm2-plan/SKILL.md, CLAUDE.md, docs/PRODUCT_SPEC.md, docs/CLAUDE_BACKLOG.md, docs/plans/TEMPLATE.md.

## 2026-11-24 — owner: own UI look, Swarve pack dropped
- Moved by CM2-SLIM run 5 to `docs/archive/DECISION_LOG_2026-11-24_to_2026-11-25.md` (still binding for the cream target look and the 2026-11-25 limits; its pack rule and hover/press values are superseded by "2026-11-26 — owner: own polished UI, no Swarve pack in the game" below).

## 2026-11-24 — owner: Robux products created (PC-8)
- Source: reported to the orchestrator by the owner's other Claude session (~19:30); the IDs were not typed by the owner in the hasseln chat. That session checked them with an Open Cloud list GET at 18:32Z (universe 10777859950): all 12 `isForSale = true`, prices as in `docs/RELEASE_CHECKLIST.md`. Icons are own art previews from `assets/art/previews`. The other 15 products were not created. Engineering created and activated nothing.
- Game passes (Config-Key → ID, name, Robux): PassCashX2 → 2101828296 (Golden Till, 99); PassReputationX2 → 2099729097 (Shining Star, 79); PassInstantDelivery → 2099165138 (Express Sleigh, 149); PassVip → 2098973055 (Evergreen VIP, 199).
- Developer products: StarterPack → 3735805319 (Tree Lot Starter Kit, 79); CashPinecone → 3735805373 (Pinecone Purse, 29); CashSleigh → 3735805396 (Sleigh Sack, 99); CashCabin → 3735805416 (Cabin Chest, 249); CashVillage → 3735805452 (Village Vault, 599); CashMountain → 3735805469 (Mountain Treasury, 1499); BoostCashX2 → 3735805526 (Cash Rush, 10); BoostRested → 3735805549 (Hot Cider Round, 5).
- Planner decision: PC-8 is resolved; CM2-46c (line 13c) enters these IDs only after a Studio `MarketplaceService:GetProductInfo` check of all 12 returns the expected name and price (any mismatch stops CM2-46c with a report). Publication stays the owner's action.
- Files: docs/CLAUDE_BACKLOG.md (PC-8, line 13c, N3, run record), docs/DECISION_LOG.md.

## 2026-11-24 — owner: recurring repo hygiene task CM2-SLIM
- Owner: the repo grows faster than it should (about 27,000 lines in `src`, a 175 KB backlog and a 145 KB decision log that agents read every task). A clean-up task runs again and again, at the smallest tier that fits.
- Planner decisions: tier S (no planner, `implementer` on Sonnet medium). Due after 8 `feat`/`fix` commits since the last run, when the backlog or decision log passes 80 KB or `CLAUDE.md` 16 KB, and before CM2-47 and CM2-48; `hasseln` checks this before it picks each task. Budgets, method, what it may fix itself and what it only files are in the backlog section "Recurring task: CM2-SLIM".
- It may archive and shorten docs and delete dead files and client, test and tool code with grep evidence. Dead code in server or shared modules and near saves, money, inventory, purchases or remotes becomes a follow-up task; splitting big Luau files waits until after CM2-48.
- Archived decision-log entries stay binding; CLAUDE.md now says to grep `docs/archive/DECISION_LOG_*.md` too.
- Files: docs/CLAUDE_BACKLOG.md, .claude/skills/hasseln/SKILL.md, CLAUDE.md.

## 2026-11-24 — owner: plot picker at session start (CM2-PP)
- Owner: the reference lets the player choose the plot from a camera view over the map; ours assigns the first free plot. Add the picker.
- Planner decisions: only the first player of a save on a server picks; teammates and reloads attach as today. Nothing is reserved while browsing; the server claims the plot only if it is still free on confirm, else `PlotTaken`. `Save.Play` without a plot id keeps the automatic choice, so tests and old clients keep working. Tier L (claim path and a new action), order 17a in the launch order, before QA (23) and the UI redesign (22a).
- Files: docs/CLAUDE_BACKLOG.md (17a), docs/PRODUCT_SPEC.md.

- 2026-11-25 owner: CM2-UI built on the Swarve pack, also in the template, superseded by 2026-11-26 "owner: own polished UI, no Swarve pack in the game"; text in `docs/archive/DECISION_LOG_2026-11-24_to_2026-11-25.md`.

## 2026-11-25 — owner: drop PC-9 (Studio FPS and world captures are not required)
- Owner (chat, in reply to the PC-9 explanation): "wir scheißen auf all das, streich das alles weg, das sind ja nur Tests".
- FPS measurements (desktop and phone) and world/art captures (Play `screen_capture` of the 3D world) no longer gate any tick and are not run. PC-9 is closed as dropped.
- Still counting: numeric and automated checks that need no capture: headless tests, `runPlaytest {mode="full"}`, `ART_ASSETS`, `MAP_WORLD`, Edit-mode steps (incl. `PreloadAsync`), HUD/GUI readings (sizes, positions, probe, HUD captures).
- Performance stays a goal, not a gate. A performance task is created only if a player-visible problem is reported.
- Planner consequences: CM2-12, CM2-13a, CM2-13b, CM2-13, CM2-14, CM2-10a, CM2-10b, CM2-10c, CM2-10 and CM2-10W ticked (their remaining checks had passed 2026-11-24); the `[ART]` log line is a non-blocking note under CM2-ASSETWARN; line 17 waits only on CM2-G12b; CM2-UV2 drops j1/j6; CM2-49 keeps its numeric touch flow; capture and FPS clauses in later Accepts no longer gate.
- Files: docs/CLAUDE_BACKLOG.md (PC-9, queue, lines 5h, 14, 17, 22a, MODEL tasks, Next run), docs/PRODUCT_SPEC.md ("Testing").
- Finding (owner-provided probe from another session, 2026-11-25 ~18:10, main @ be3489e): Play capture shows the 3D world (1564x730, no longer black); client RenderStepped over 10 s mean 15.0 FPS (min 14.6, max frame 68.5 ms), so the 15-FPS cap persists but no longer gates; Rojo in sync (live Studio has the CM2-UVF13 code); console: `rbxassetid://203785492` warning 5x, no Lua errors.

## 2026-11-25 — owner: compact UI on phone (CM2-UI)
- Owner: the new UI must be smaller, otherwise it is far too big on a phone.
- Previous rule: "Big tap targets", buttons at least 48 px on phone, primary 56 px (2026-11-24). New rule: buttons 44–52 px (today's `UiTheme.MinTouch` 44 stays the minimum); on phone every window at most 70 % × 80 % of the safe area, HUD at most 20 % of the screen, body text 14–16 px, titles at most 24 px, and no screen bigger on phone than before CM2-UI. The pack's frame sizes are not taken over; its images are scaled into these boxes.
- Planner decisions: the limits are checked headlessly from the `UiTheme` layout functions for the phone sizes in `UiTheme_Test` (box areas and sizes, a baseline of today's phone boxes taken before CM2-UI starts) and visually in the Device Simulator shots. Hover growth (110 %) runs through a `UIScale` and does not count against the limits.
- Files: docs/PRODUCT_SPEC.md ("UI look"), docs/CLAUDE_BACKLOG.md (22a (c), (e)).

## 2026-11-26 — Owner: PassCashX2 test purchase skipped (N3b, CM2-46c)
- Owner decision in chat ("gar nicht testen"): CM2-46b playtest step 7b (PassCashX2 test purchase) is not run, because the test account already owns the pass. Gate A line 13c is ticked on 7a, 7c, 7d and the idempotency replay (PROGRESS 2026-11-26 N3b). The simulated pass path stays covered by CM2-46a steps 51-53. No code or config change.

## 2026-11-26 — owner: supplier orders with sizes, quantities and a cart (CM2-SUP)
- Owner noticed that only one tree of a species can be ordered at a time. Cause: the Supplier tab sends a fixed Medium, quantity 1 for orders and sell back (deferred in CM2-G6 "to CM2-40 and later Supplier tab work", never filed); with one order per bay the 4 bays fill after 4 clicks.
- New task 18a **CM2-SUP** (tier L, `planner-high`), right after CM2-G11 in the launch order: the reference's buy rows (species × size, −/quantity/+/MAX, demand tags), cart with bay and delivery info, one-click recommended order, sell back per row with ALL; the cart is one atomic, idempotent server order. Protocol shape, bay packing and any schema change are for `planner-high`.
- Files: docs/CLAUDE_BACKLOG.md (18a, N6).

## 2026-11-26 — owner: missing reference features go into the version 2 update
- Comparison of the reference game with our game (2026-11-26) found 8 reference features with neither code nor task. Owner: plan them, but for the first update after launch, not before release.
- Backlog "Version 2 update", lines 38–45: CM2-V2-SPT Robux special trees orderable, CM2-V2-PDC premium decor works, CM2-V2-MOVE move a display tree, CM2-V2-ORD recent orders with status, CM2-V2-SNOW falling snow, CM2-V2-HIDE hide the HUD, CM2-V2-GIFT gift button, CM2-V2-QSKIP quest skip for 5 Robux. At launch the special-tree and premium-decor shop items stay "Coming soon" (`ready = false`).
- Files: docs/CLAUDE_BACKLOG.md, docs/PRODUCT_SPEC.md ("Monetization and events").

## 2026-11-26 — owner: vehicle art and village infrastructure are required for version 1
- Owner: the vehicle models must ship in version 1, and the surroundings must not look empty: not only decor but infrastructure, so there is something between the plots.
- CM2-14W (vehicle art in the world) is marked required for version 1. New CM2-10I (infrastructure models and placement contract: utility poles with wires, bus stops, mailboxes, hydrants, road signs, snow stakes, guard rails, utility boxes, bins, a garage shed, a village shop and a fire station) and CM2-10IW (placement in `MapLayout`/`MapWorld`), both in Gate B before CM2-47. Budget on top of CM2-10DW: ≤ 120 models, ≤ 40000 triangles, ≤ 300 MeshParts, ≤ 10 night lights (map ≤ 562 models, ≤ 68 night lights).
- Files: docs/CLAUDE_BACKLOG.md (launch order, CM2-14W, CM2-10I, CM2-10IW), docs/PRODUCT_SPEC.md ("Art").

## 2026-11-26 — owner: faster work, shorter tests, less usage
- Owner: Claude Code should work faster, the tests should be shortened, and usage matters; the same changes go into the template repo.
- Measured: the headless suite takes 2.5 s but prints 690 PASS lines into every agent; the Studio full run has 69 steps and took 747 s (BUILD cm2-13w), and it ran for almost every task (tier L, MODEL, world geometry); plans reached 34 KB against a 30 KB budget; every agent re-read `CLAUDE.md` and loaded its skills.
- Previous rule → new rule: Studio now for tier L, MODEL, saves, money, inventory, purchases, world geometry, else every third task, always starting with the full run → Studio now only for saves, money, inventory, purchases, world wiring or a milestone's last task, else every fifth task; a playtest is the smoke run plus the task's own steps; the full run only at the end of a hasseln run, for QA/release tasks and for runner or core-loop changes; after a fix only the failed steps plus smoke. Every agent loads its skills → only the planner does and copies the applicable checks into the plan's "Skill checks" (TEMPLATE). Plan budgets S/M/L/MODEL 12/20/30/12 KB → 6/10/16/8 KB, amendments 4 → 3 KB. New: agents do not re-read `CLAUDE.md`, read only the parts of files a step touches, run the headless suite filtered to failures and the summary, run checks once at the end, keep reports to 15 lines and PROGRESS entries to 10 lines, prefer numeric Studio readings over captures.
- New task 18g **CM2-FAST** (M) right after CM2-G11: `runPlaytest {mode = "smoke"}` (≤ 12 core steps, ≤ 180 s), the `only` step filter, and `docs/TEST_PLAN.md` cut to ≤ 20 KB. Until it lands, the playtester keeps running the full run.
- Files: CLAUDE.md, .claude/agents/{implementer,reviewer,playtester,planner,modeler}.md, .claude/skills/cm2-task/SKILL.md, .claude/skills/hasseln/SKILL.md, docs/plans/TEMPLATE.md, docs/PRODUCT_SPEC.md ("Way of working"), docs/CLAUDE_BACKLOG.md (18g, N6); template repo the same files (game-task).

## 2026-11-26 — owner: own polished UI, no Swarve pack in the game
- Owner (chat): the Swarve Essential UI Pack is not used for our game. We keep the current look (`UiTheme` tokens, `UiKit` builders) but make it nicer and more modern so it does not look like generic "AI slop", e.g. buttons grow on hover with press feedback, and generally everything looks cooler and more modern. On the template: "das Pack bleibt im Template-Repo, aber für unser Spiel benutzen wir es nicht".
- Previous rule (2026-11-25 "owner: CM2-UI built on the Swarve pack, also in the template"): CM2-UI uses the pack's layout patterns, images, icons, fonts, strokes, gradients, sounds and button tween. New rule: CM2-UI is our own style on `UiTheme`/`UiKit`; no image, icon, font, sound or layout from the pack or any other UI set in the game; no image upload needed, so CM2-UI no longer depends on PC-2 or an owner upload. The 2026-11-24 cream direction and the 2026-11-25 compact-phone limits stay.
- Planner decisions (values in backlog 22a): hover 105 % in 0.15 s Quad Out, press 95 % in 0.08 s, release 0.15 s Back Out, through `UIScale`; click sound from the Roblox audio library (volume 0.5, recorded in `docs/AUDIO.md`), no hover sound; `UICorner` 8/12 px, 2 px `UIStroke`, same-hue `UIGradient` (≤ 8 % lightness shift), image-free shadow frame (offset 4 px, transparency 0.7), window open 0.18 s and close 0.12 s; style guide in `UiTheme` plus `docs/UI_STYLE.md` (≤ 4 KB). Checks are numeric (headless scans and builder counts, Studio UI probe 0 clipped/overlapping/truncated, 0 buttons missing `UIScale`/`UICorner`/`UIStroke`); captures gate nothing (owner 2026-11-25).
- Template: 22b CM2-UI-TPL no longer packages "CM2-UI's Swarve-based look"; it builds the optional add-on from the pack itself (values from `INVENTORY.md`, the pack's 110 %/90 % tween), depends no longer on CM2-UI, becomes M (the planner settles its API) and runs after 25c (not launch-critical). `assets/third_party/swarve-essential-ui/` (`LICENSE.md`, `INVENTORY.md`, the gitignored `.rbxl`) stays as the template's licence record; the game must not use it, and CM2-44 does not delete it. (Superseded 2026-11-29: CM2-CLEAN1 removed it from this repo.)
- Files: docs/PRODUCT_SPEC.md ("UI look"), docs/CLAUDE_BACKLOG.md (rules for the order, N6, N7, 22a, 22b, CM2-44 note).

## 2026-11-27 — owner: launch on the 1st Advent, most important first, UI included
Owner (chat, verbatim): "okay dann kommen die wichtigsten zuerst damit am ersten advent launch ist dazu gehört auch die ui". The remaining Gate B (~17 tasks) does not fit before 2026-11-29, so the order is cut by priority. Binding list: "1st Advent launch list (owner 2026-11-27)" in `docs/CLAUDE_BACKLOG.md`; PRODUCT_SPEC top section updated.
- Launch list, in order: CM2-14W (running; finish) → owner actions PC-13 (client viewport) and PC-12 (tutorial phone time → CM2-49T) by the morning of 2026-11-28, friends test optional → CM2-SUPC as one batch with the queued client readings of CM2-A1, CM2-45 and CM2-GATEW (ticks 18a, 19, 20) → 22a CM2-UI → 22 CM2-43 → art required for version 1: CM2-10D → CM2-10DW → CM2-10I → CM2-10IW → CM2-SLIM if due → 23 CM2-47 → 24 CM2-48 → 25 CM2-50a.
- Deferred to Gate C (2026-12-06), at its start in this order: 21 CM2-G18 (audio), CM2-13D (desk), CM2-44 (CC0 art removal), CM2-ARTREF (needs PC-1). After launch: 25a–25c CM2-SPLIT-a/b/c, 22b CM2-UI-TPL.
- Cut line: what is not done when the owner decides on 2026-11-28 is listed in the CM2-50a summary as "out of 1st Advent launch"; the owner then picks 2026-11-29 with the reduced scope or 2026-12-06. The Go/No-Go stays the owner's.
- Planning rationale (planner): two paths, so a run never idles. The feature/UI path (CM2-SUPC, CM2-UI, CM2-43) needs the Studio client and is blocked by PC-13 until the owner fixes it; the art path (10D → 10DW → 10I → 10IW) needs no client UI. While PC-13 is open the art chain runs first; once PC-13 is resolved, SUPC, UI and 43 go before the remaining art tasks. QA, checklist and Go/No-Go (47, 48, 50a) close the list on whatever is done.

## 2026-11-27 — owner: usage improvements from the deep research
- Owner: implement all points 1–8 of the deep-research result (103 agents, 21 sources, 23 of 25 claims confirmed; Claude Code docs fetched 2026-11-27) in both repos.
- Done now: (1) the 29 roblox-brain skills and cm2-modeling are `user-invocable-only` through `skillOverrides` in `.claude/settings.json` (their descriptions no longer ride on every request; agents read them by path; support in Claude Code 2.1.287 not confirmed by the docs, harmless if ignored); (2) `CLAUDE.md` 12.7 → 8.1 KB: the Skills section moved unchanged to `docs/SKILLS_POLICY.md` (read by the planner and the planning chat; binding as before), the done P0/P1 list and the hook details shortened, the four rules every agent needs stay inline; (3) the playtester starts without `CLAUDE.md` (`omitClaudeMd`, v2.1.271+) and carries its four project rules itself; (5) cm2-task bundles 2–3 tier S tasks with disjoint files into one implementer and one reviewer run; (7) a project `Explore` agent on Haiku without `CLAUDE.md` overrides the built-in, which used the parent's model; (8) every agent report: no diffs, logs, file contents or passing-test lists.
- Planned: (4) CM2-BLIDX backlog index ≤ 8 KB for hasseln, backlog ≤ 40 KB; (6) CM2-CHECK one check command with a one-line result. Both docs/tooling only, at the start of Gate C (after the 1st Advent launch list), so the launch sprint is not disturbed.
- Owner action (not verifiable from the repo): turn off app plugins and connectors that this project does not use (Unity, Small Business, Adobe, Figma, Legal, Cellcog, Data, Engineering, Kotlin, Shopify, Gmail, Calendar, Drive …); they add skill descriptions and server instructions to every request of every session and agent.
- Files: CLAUDE.md, docs/SKILLS_POLICY.md (new), .claude/settings.json, .claude/agents/{planner,implementer,reviewer,playtester,modeler,Explore}.md, .claude/skills/cm2-plan/SKILL.md, .claude/skills/cm2-task/SKILL.md, docs/CLAUDE_BACKLOG.md (CM2-BLIDX, CM2-CHECK, Deferred); template repo the same (game-plan, game-task, blender-modeling).

## 2026-11-27 — CM2-UI1 style kit: deviations from 22a (reviewer)
- Close motion: the window hides at once (keeps modal and test state); only the shadow and dim fade out in 0.12 s. Open fades only shadow and dim (no CanvasGroup: it clips strokes).
- Click sound: engine content `rbxasset://sounds/volume_slider.ogg`, volume 0.5 (no asset ID, upload or licence; no AUDIO.md before CM2-G18); 22a2 records the source in `docs/UI_STYLE.md`.
- `AutoButtonColor` is set only in `UiKit.button` (Amendment 1): the kit owns hover and press; 14 client assignments removed.
- World lot sign (`WorldService.lua:524`) follows the `CornerRadius.Panel` token: corner 12 instead of 14 (visual only).
- Known gap for 22a2: buttons disabled only by colour or transparency while `Active` stays true (SupplierTab `setEnabled`, BreakAreaMode, StockingMode, EmployeesTab, LandTab) still scale on hover and press; their click guards are unchanged.
- No settings screen exists, so the kit has none to cover.

## 2026-11-28 — CM2-UI2 cream palette: deviations from the plan (reviewer)
- Reading (f) passes only as "Finder dim gone when the picker opens": `PlotPicker.open` runs `closeModals`, and the picker's DisplayOrder (21) is below the Finder's (25), so a picker over the dim cannot occur.
- The title band fills the title label's own box (inside `HeaderInset` padding 10), not the full window width.
- Toast and HUD chips are cream now (Panel and Toast tokens are 255,244,217).
- `StudioUiHook` `interact` returns `{ok=false, error="Disabled"}` for any non-interactive button (`Active` false or `KitDisabled`), in every state.
- Not covered: `LotGate.SignBoard` Name labels stay `DarkText` (the plan names only the lot sign `signLine`); the Advent and Event window audit waits for an open event season (see the queue).

## 2026-11-28 — CM2-UI3M phone Lot Manager: deviations from the earlier design (reviewer)
- Phone tab column scrolls: 6 tabs of 48 px pitch do not fit the 162-299 px window body, so 3-4 of 6 are visible with a 4 px scroll bar; the selected tab is kept in view. Desktop and tablet tab boxes are unchanged.
- Phone Supplier rows are 88 px (two lines, pitch 92, controls stay 44 px) instead of 44 px, so 14 px text keeps the full width. The CM2-SUP row test bound is now `rowHeight`.
- Phone Pricing card is 160 px (pitch 168), so one whole card fits the phone page.
- Phone Lot Manager window padding 6 px (was 8); tab column width 100 px (PROVISIONAL engineering values).
- Not covered: Employees and Land page reflow and the 12-13 px Pricing card text; 22a4 CM2-UIP readings decide.

## 2026-11-28 — CM2-10IW infrastructure in the world (engineering)
- Plan: `docs/archive/plans/CM2-10IW.md`. The 77 CM2-10I pieces stand in the new group `Map.Infrastructure` from `MapLayout.INFRA_PAIRS` / `INFRA_SINGLES` (contract values verbatim); totals 489 / 203580 / 1572, NightLights 59.
- Sign text swapped against the contract: the art's top arrow points model -X (west on the north sign), so "Village Square on N" of the contract becomes "Bridge" on top of the north board and "Village Square" on top of the south board; the speed signs read "20" (`mapSignSpeed`, same in en and de).
- Wires are straight Beams (no sag) parented to the `from` pole, so a pole that streams out takes its beam with it; no Parts for wires.
- Night lights reuse `MapWorld.nightLight` with `DayCycle.LampLight` through `addLampLight` (now via `findAttachment`) for `LIT_PATHS` (LampPost, BusStop, VillageShop); no new light config.

## 2026-11-28 — CM2-47 end-to-end, multiplayer and security QA (planner)
- Plan: `docs/archive/plans/CM2-47.md`. The exploit pass is the full-mode steps 74–77 (`Steps/Exploit.lua`), which send raw requests into the real handlers through the new hook command `rawAction`, plus the client probe C1 through the real network path. No product, validation, save, money or purchase code changes; defects become their own tickets (remote, money and purchase fixes tier L).
- "Captured from the road" stays BLOCKED (the Play capture is black); soak `03b HQ2_MIRROR` measures the mirrored HQ instead. The 55 FPS gate is soak `03a`; "nothing left" is soak `04 LEAK_CHECK`.
- Asserts are `ok == false` plus invariants; error codes go in the detail and are not pinned. A defect is an unexpected `ok`, `InternalError`, a script error or a broken invariant.
- `prompt` takes an optional `plotId` (a string, else `BadArgument`) for `kind = "checkout"`, so step 75 can trigger another plot's counter. Full mode has 78 steps (BUILD `cm2-47`), soak 8.

## 2026-11-28 — owner: Go/No-Go: launch 2026-11-29, reduced scope
Owner (chat, 2026-11-28, answering PC-16, verbatim): "morgen". Meaning: launch on 2026-11-29 (1st Advent) with the reduced scope of the CM2-50a Go/No-Go summary (`docs/PROGRESS.md`, entry "CM2-50a"). The owner did not say whether the game is already published; it is treated as not yet published.
- Release candidate: `debc1cb`. The owner publishes the release build of `debc1cb` (`release.project.json`, art verify `0 pending, 0 failed`) per `docs/RELEASE_CHECKLIST.md` Part B. Engineering publishes nothing.
- Out of the launch (ship later as updates the owner publishes): CM2-49T (line 14 phone time, PC-12), 18a4 CM2-SUPP and 22a4 CM2-UIP (phone and German readings, PC-14), 22a3d CM2-UI3H (phone HUD, PC-15).
- After the pick: the PC follow-ups and CM2-SLIM9 land on `main` as post-launch updates; the "waits for PC-16" conditions are lifted. Gate C keeps its own start (2026-12-06 target).
- While the owner builds the release, agents leave the working tree alone; the owner builds from a separate worktree or clone (`git worktree add ../cm2-release debc1cb`), not by `git checkout debc1cb` in the shared checkout (`RELEASE_CHECKLIST.md` B6 step 1).

## 2026-11-28 — owner: pre-launch UI, lot layout and parking tiers; RC `debc1cb` superseded
Owner (chat, 2026-11-28 ~13:25, German, paraphrased faithfully; four Studio screenshots: plot top view, lot view, Lot Manager "Land" tab, gate view): "ganz wichtig, dass das alles noch vor dem morgigen Launch kommt" (it must all land before tomorrow's launch).
- (a) UI: "die ganzen Sachen sind immer so abgeschnitten": nothing may be cut off. Seen: the left HUD rail buttons touch the left screen edge; the plot label under the top-right pills crowds them (and reads "Plot Plot_01"); Lot Manager page headings (e.g. "Land") are far too bold to read. → CM2-UIFIX.
- (b) Lot layout: the sales counter moves to the front, at the HQ ("Hub" = the HQ stand, planner reading); the fence encloses the whole plot except where deliveries happen (the right side: bays and truck lane); the gate sits centred in the front fence; the parking spaces move to the front, outside the fence and gate. → CM2-LOTLAY.
- (c) Parking: looks better, sits outside the fence at the front, and is upgradable for money: 1 car space at the start, then 2, up to 4 (planner reading: one space per tier). → CM2-PARK.
- (d) Traffic (same chat, same priority): customer cars must not appear in front of their space and vanish when pulling out; they arrive along the village road from the map entry (bridge side), turn into the parking and, when leaving, drive back onto the road and along it until they leave the map. Several ambient cars drive the road without entering any lot. Performance (car cap), collisions with customers and the supplier truck are planned in the task. → CM2-TRAFFIC.
- This supersedes the OBSERVED reference values "parking tier 1 = 2 spaces; tier 2 = 4 spaces for $600" (`GameConfig.Progression.Parking`, CM2-G9a) and the HQ row "Parking tier: 1 of 2". New ladder (spaces and prices OWNER DECIDED, see the amendment below): tier 1 = 1 space, free; tier 2 = 2 spaces, $400; tier 3 = 3 spaces, $1,200; tier 4 = 4 spaces, $4,200. HQ: see the amendment below; the Sales Tent requires tier 1.
- Amendment (owner, chat 2026-11-28, later the same day): "parking prices must be much higher": tier 2 $400, tier 3 $1,200, tier 4 $4,200 (OWNER DECIDED), replacing the PROVISIONAL $150/$250/$350 (which kept 2 → 4 spaces at the old $600 total; now 1 → 4 spaces costs $5,800). Consequence: the earlier planner reading "Timber Pavilion, Alpine Hut and Mountain Chalet require parking tier 4" would put $5,800 of parking in front of a $2,500 Pavilion upgrade. Replaced by a graded gate, PROVISIONAL (owner-adjustable; the one point for the owner to confirm): Sales Tent tier 1, Timber Pavilion tier 2 (2 spaces, $400), Alpine Hut tier 3 (3 spaces, $1,600 total; HQ cost $50,000), Mountain Chalet tier 4 (4 spaces, $5,800 total; HQ cost $600,000). This departs from the OBSERVED Pavilion prerequisite "4 parking spaces" (reference ladder 2 → 4 spaces for $600); the reference's money scale does not carry over to the new prices. The save migration below stands unchanged: existing saves keep every space and pay nothing (old 4-space saves hold tier 4, worth $5,800 at new prices).
- Save migration (schema 23 → 24, idempotent, no money moves): old tier 1 (2 spaces) → tier 2; old tier 2 (4 spaces) → tier 4. No save loses a space; only new saves start with 1 space.
- Release: RC `debc1cb` (CM2-50a) is superseded and must not be published. The launch build is the new RC from CM2-RC2 (after CM2-UIFIX, CM2-LOTLAY, CM2-PARK and CM2-TRAFFIC; full `runPlaytest`, RELEASE_CHECKLIST B6 and the PC-16 entry name its SHA). Launch date unchanged (2026-11-29). If these tasks cannot pass in time, launching later or on `debc1cb` is the owner's call.
- Amendment 2 (owner, chat 2026-11-28, later): parking split, 2 spaces left of the gate and 2 right; the area in front of the gate stays free (OWNER DECIDED; positions PROVISIONAL, CM2-PARK Amendment 1).
- 2026-11-28 ~15:10 Amendment (owner, chat: "Das mit dem Autoverkehr lassen wir."): CM2-TRAFFIC is dropped from pre-launch item 0a and deferred to "After launch" (backlog 37c); its plan docs/plans/CM2-TRAFFIC.md (incl. Amendment 1) stays ready but needs the owner's OK to schedule; CM2-RC2 now depends on CM2-UIFIX, CM2-LOTLAY and CM2-PARK only, and customer cars keep today's arrive-and-park behaviour for the launch.

## 2026-11-28 — CM2-LOTLAY lot layout (engineering)
- Plan `docs/archive/plans/CM2-LOTLAY.md`; values PROVISIONAL (owner decision (b) above). `Placement.CarPark` (spaces x -5, 5, -15, 15, depth 40, pad 8 x 12, door depth 33, apron x -28..20 depth 27..59) and `Placement.Gate` (x 0, posts ±8.9) are the only source for CM2-PARK and CM2-TRAFFIC.
- Counter at (-14, 16.5) facing the road, cashier at (-14, 14); the queue is an L toward the gate: slot 1 (-14, 19.5), slot 2 (-14, 23), slot 3 (-10.5, 23), slot 4 (-7, 23). Entry point inside the gate per space: x -1.5, 1.5, -3.5, 3.5 at depth 20.
- KeepClear: `Checkout` -18..-5.5 x 13..25 and `Gate` -5.5..5.5 x 13..27 replace `Parking` and the old Checkout; both lie inside the old `Parking` box, so saved layouts stay legal (no schema change). Decorative fences: none (`DecorFences = {}`).
- Fence: Back, Left over the full depth, FrontLeft and FrontRight around the gate gap, Right (level >= 1) behind the starter lot; the right side stays open for deliveries. 27 + 2 x level pieces.
- NPC router: the gate fences are inflated obstacles (after Bays) and corner nodes must lie in the walk area (lot plus 8 studs of front apron, z <= 35); routes stay pure lot-frame data, no PathfindingService.

## 2026-11-28 — CM2-PARK parking tiers and car park (engineering)
- Plan `docs/archive/plans/CM2-PARK.md`. Ladder 1/2/3/4 spaces for $0/$400/$1,200/$4,200 (OWNER DECIDED); HQ gate `HQ_PARKING_GATE = { 1, 2, 3, 4 }` in `GameConfig` (PROVISIONAL, one line for the owner to change); `Customers.BaseParkingSpaces = 1`.
- Save schema 24: `Progression.migrate23` maps old tier 1 -> 2 and 2 -> 4 (same spaces), only on `schemaVersion == 23`; no money or order field moves; the legacy v1 path gets tier 2 (it had the old 2 spaces). Studio check: `legacyParking {tier}` rewrites the shadow's stored save through `updateSaveRecord` (UpdateAsync) only while it is out and unlocked.
- No live drive-pasts: `npcArrive` no longer counts `drivePastCustomers` on `NoParking`; the car is held in `CustomerNpcService` (runtime `_held`, no per-frame work) and retries each 5-s pass; `heldSince(companyId)` and `snapshot().held` are the interface for CM2-TRAFFIC. The headless `simulateCustomerVisits` still counts drive-pasts.
- Fixture spots (PROVISIONAL): sign (-21.5, 30.5), lamps (±13.5, 30.5), inside the inflated `FenceLeft`/`FenceRight` obstacles (no NPC route) and fence-side of the pads (no car); `ParkingArt.footprints()` for CM2-TRAFFIC.
- Amendment 1 layout: spaces x -13.5, 13.5, -22.5, 22.5 (pads 7 wide), drives `CarPark_DriveL` (always) and `CarPark_DriveR` (from 2 spaces), corridor x -10..10 free, apron and Cars keep-out x -26..26; utility poles 05, 07, 09 move from x -82, 24, 134 to -75, 35, 145 (lot x 35, out of the right drive; order and wires kept).
- Land tab: "Parking tier n of 4 · k spaces" ("1 space" on tier 1); the HQ row `landRowParkingTier` stays "have of need" ("Parking tier: 1 of 2" for the Pavilion), which under the graded gate replaces the backlog's "of 4".

## 2026-11-28 — owner: UI clipping, background music, RC3; RC `ce265b6` superseded
Owner (chat, 2026-11-28 ~16:15, German, paraphrased faithfully; one Studio screenshot of Lot Manager → Supplier on desktop). Publication: "wir veröffentlichen noch nicht"; the owner has not published.
- (a) UI clipping, "most important": in the Lot Manager and in every opened window things are cut off at the sides ("Das ist scheiße"). Seen: left tab outlines cut at the rail edge, "Buy trees"/"Sell back" cut at the top, "+"/"MAX" cut at the right edge of the list, the last row cut at the bottom. CM2-UIFIX checked text bounds and the HUD rail only. → CM2-UICLIP (M): one `UiTheme`/`UiKit` inset rule (stroke + hover growth), a probe for strokes and hover boxes against their clipping ancestor, 0 problems in every desktop window.
- (b) Background music now, before the radio: calm ("chill") music from Roblox's own audio library. → CM2-MUSIC (L, `planner-high`: persisted per-player music volume, PRODUCT_SPEC audio line "separate volume settings"). Track IDs are verified in Studio (creator Roblox), never guessed, provenance in `docs/AUDIO.md`; radio, effects and effects volume stay in CM2-G18 (Gate C). Amendment (owner, chat 2026-11-28): the music is Christmassy; source rule widened to Roblox's licensed music library (creator Roblox 1, APMOfficial 7462718749 or DistrokidOfficial 7135127272; AssetTypeId 3, loads in Studio); owner approved the 4 tracks 9047801895, 140169923347660, 119871365837884, 1838667168 by preview link ("ja nimm die 4"); provenance docs/AUDIO.md.
- (c) New RC after (a) and (b): CM2-RC3 (full `runPlaytest`, soak, release build, art verify, RELEASE_CHECKLIST and backlog name the new SHA). RC `ce265b6` (CM2-RC2) is superseded and must not be published; `debc1cb` stays superseded. When to publish stays the owner's call.
- Order: launch item 0b CM2-UICLIP → CM2-MUSIC → CM2-RC3, ahead of the PC follow-ups.

## 2026-11-28 — CM2-MUSIC (engineering)
- Plan `docs/plans/CM2-MUSIC.md`. The music volume is the optional profile field `musicVolume` (finite in [0, 1], two decimals, nil = default 0.5) **without** a `SaveProfile.VERSION` bump, like `tutorialOffered`, `daily` and `advent`: older servers ignore and keep it, a bump would make them refuse every profile. Per player, not per save, so not in `BusinessState`.
- `Settings.SetMusicVolume {volume}` goes through `PlayerSettingsService` (main.server.lua, never `companies:handle`): validate, rate limit 6 per 30 s, busy guard `SettingBusy`, clamp and round on the server, one `UpdateAsync` per change, no write when unchanged; the player attribute `MusicVolume` carries the stored value to the client.
- Client: `SoundGroup` `Music` under `SoundService` with one `Sound` per `GameConfig.Music.TrackIds` entry, fade in/out, a gap and wrap-around; the click sound `UiClick` stays outside the group. Music panel on the HUD rail (slot 80), compact via `UiTheme.Dialogs.Music`.
- `TrackIds` are the 4 owner-approved Christmas tracks from Roblox's licensed music library (plan Amendment 1, OWNER DECIDED; provenance `docs/AUDIO.md`); every other `GameConfig.Music` value is PROVISIONAL. An empty list stays a safe fallback (no music, Music button hidden).

## 2026-11-28 — owner: snow, hide HUD, recent orders, RC4; RC `f181bb9` superseded
- Owner in chat ~17:30: before the launch on 2026-11-29 (publication still tomorrow, owner's call) four small tasks land, then a new release candidate. OWNER DECIDED.
- Launch item 0c, ahead of every other item: 42 CM2-V2-SNOW (falling snow, client only) → 43 CM2-V2-HIDE (hide the HUD, rail button and key U) → 41 CM2-V2-ORD (recent orders with status in the Supplier tab) → CM2-SLIM9 (MissingArtAsset Trees/FrostcrownFir/Small) → CM2-RC4 (full `runPlaytest`, soak, release build and art verify, RELEASE_CHECKLIST and backlog name the new SHA, as CM2-RC3). The three V2 tasks leave the "Version 2 update" list for this launch; IDs kept.
- RC `f181bb9` (CM2-RC3) is superseded and must not be published; `ce265b6` and `debc1cb` stay superseded.
- Planner: SNOW, HIDE and SLIM9 are tier S without a plan; ORD is M with a plan (delivered orders leave `pendingOrders` at unload, so "Delivered" is session memory on the client; no save field, else L). SLIM9's cause is known: the Studio playtest step Trees (e) requests that path on purpose to test the primitive fallback; the warning is documented as expected. Their desktop Studio steps run inside CM2-RC4; phone readings join the CM2-UIP queue (PC-14).

## 2026-11-28 — owner: vibe pass before the launch (light, forest, greenery, trees, UI art); RC5
One record for two parallel planning sessions of the same evening (the "look update" CM2-LOOK1..4 and the "vibe pass" CM2-VIBE1..4); the LOOK IDs are retired, the content is merged into the VIBE list. OWNER DECIDED.
- Owner, session "look update" (chat, German, paraphrased): our game lacks the reference's vibe; trees should be "viel dicker" so it is less open; "die Bäume um die Hubs müssen viel größer und dichter sein, damit das so ein bisschen eingeengt ist"; the quality looks much worse; the reference UI looks "100-mal geiler". Picked: UI from our own illustrated art (not the Swarve pack); timing "heute noch vor dem launch". Then: the UI art is made with the Figma MCP.
- Owner, session "vibe pass" (~19:50, after comparing the reference screenshots with ours): "die Bäume sind viel dicker, das heißt, es ist nicht so offen. Irgendwie sieht alles ein bisschen schöner aus". Earlier "Fange noch nicht an … 3D-Modellen oder UI", then "mach das" for four packages: light and colour, dense forest with warm lot ground, bushes/grass/string lights, illustrated HUD icons with chunky buttons; then a new RC. The approval stands.
- Binding rule (PRODUCT_SPEC: look, map, names and models are our own): take over qualities (density, warmth, liveliness), never the reference's models, icons or layout.
- Findings (planner, from the code): no `Lighting` properties in `default.project.json`/`release.project.json` (engine defaults; `DayNight.client.lua` sets only `ClockTime` and `OutdoorAmbient`); no Atmosphere, Bloom, ColorCorrection or SunRays; 0 `ImageLabel`/`ImageButton` in `src/client`; firs have 5-6 flat tiers with gaps, desaturated green and grey snow; forest zones hold about 11 clusters per 170x240-stud zone and one fir row in the 15-stud plot gaps; map today 203,580 triangles / 1,572 MeshParts.
- Launch item 0d, ahead of every open item: CM2-VIBE1 light and colour (M; Technology Future and shadows set in the project files, values in config, day/night blend) → VIBE2 dense forest wall and warm lot ground (M; near trees ≥ 1.6x, plot gaps ≥ 3x, no view through from the road; ≤ 260k triangles / 2,100 MeshParts) → VIBE3 bush, grass tuft, stump art (MODEL) → VIBE3W greenery and string lights (M; ≤ 290k / 2,400) → VIBE5 fuller tree art (MODEL, ex LOOK2; footprint and pivot ±10 %) → VIBE4A UI art in Figma (MODEL, 2D; needs PC-17) → VIBE4 chunky illustrated HUD and windows (M) → CM2-RC5 (S).
- UI art route: designed by us in Figma through the Figma MCP; the owner approves the mockups there; PNGs in `assets/ui/` plus the file link as provenance; upload through the Roblox Studio MCP `upload_image` or Open Cloud to the owner's account (asset creation, no purchase); IDs in one shared module that builds `rbxassetid://` from numbers (`MusicSettings.soundId` precedent, so `ui_scan` stays 0); a pending or rejected image falls back to today's flat style with text. Layout stays Luau through `UiTheme`/`UiKit`; no Figma import plugin; no Figma community kit without a recorded licence. Moderation can delay images; it never blocks the RC. PC-17 (Figma connector) blocks VIBE4A and VIBE4; the other tasks go on.
- "CM2-UI needs no image uploads" (2026-11-26) is superseded for VIBE4A/VIBE4; "no Swarve pack in the game" stays. No FPS gate (owner 2026-11-25) applies; the LOOK drafts' "min FPS ≥ 45" is dropped.
- RC `a8c8ef3` (CM2-RC4) stays the fallback the owner may publish until CM2-RC5 passes; then it is superseded. Cut line: what is not done when the owner publishes comes as the first update; when to publish stays the owner's call.
- Amendment 2026-11-28 evening (superseded the same evening by "owner: full UI redesign in cream/beige, built by the Basechat session" below) (owner, relayed by the parallel "Basechat" session; owner chat verbatim: "Figma plus Firefly, gib es weiter"), OWNER DECIDED: CM2-VIBE4A splits its tools. Figma (Figma MCP) makes the frames, header bands, buttons and overall layout; Adobe Firefly (Adobe connector "adobe-for-creativity" in the Claude app) makes only the painted, sculpted icons in the style of the owner's thumbnail (coin, tree, gift, calendar, …). Icons are placed in the Figma file so the style stays consistent, then exported to `assets/ui/` and uploaded as before. Provenance: per Firefly icon the source "Adobe Firefly", prompt and date in `assets/ui/README.md`; no other AI image services. Fallback without the Adobe connector: the icons are drawn as vectors in Figma. PC-17 now covers the Figma and the Adobe connector; the rest of the UI art route above stays. Files: docs/CLAUDE_BACKLOG.md (PC-17, VIBE4A, 0d), docs/DECISION_LOG.md.

## 2026-11-28 — owner: full UI redesign in cream/beige, built by the Basechat session; PC-17 obsolete (partly superseded)
Source: owner chat 2026-11-28 evening (German), relayed and translated by the parallel "Basechat" session. OWNER DECIDED. Supersedes the "Figma plus Firefly" amendment and the "UI art route" bullet of "vibe pass before the launch" (above); the rest of that entry stays. **Partly superseded** the same late evening by "owner: UI v2 from Figma, static skins uploaded" below: its "Figma, Adobe Firefly and every AI image service are dropped", "icons drawn by us in code" and "no uploads" parts no longer hold for Figma (Firefly and AI image services stay dropped); ownership, cream base and the rest stay.
- Owner (translated): "then build the UI without screenshots. I want you to build everything we have in UI now. It should not have the classic Roblox look with all the green, blue and red colours, but more of a creamy beige look, modern and good-looking. Not buggy, not too AI-looking, and logical for a human." The owner named today's UI (rail of 8 identical beige text buttons, top-bar pills, placement bar) as the example of the "AI look".
- CM2-VIBE4A and CM2-VIBE4 merge into one task, **CM2-VIBE4 full UI redesign**: every screen through `UiTheme`/`UiKit`, our own vector icon set (drawn by us in code or as hand-built vector PNGs), cream/beige modern style, no classic Roblox green/blue/red. Figma, Adobe Firefly and every AI image service are dropped (the owner wants nothing AI-looking); "no Swarve pack in the game" stays. Image IDs, if any, keep the one-shared-module rule (`ui_scan` 0) and the fallback to a text label.
- Owner and ownership: the Basechat session plans and implements it in its own git worktree and branch, in the files `src/client` UI files, `src/shared/UiTheme*`/`UiKit*`, the UI keys in `src/shared/Localization.lua`, `assets/ui/`, their tests and `docs/plans/CM2-VIBE4*.md`; other sessions do not edit these files meanwhile. It rebases onto `main` before merging; its Studio steps go into the CM2-RC5 queue.
- PC-17 (Figma and Adobe connectors) is obsolete and blocks nothing.
- CM2-RC5 waits for the Basechat UI merge until the owner's publish time; if it is not merged by then, RC5 runs without the UI and the redesign ships as the first update. When to publish stays the owner's call.
- Files: docs/CLAUDE_BACKLOG.md (header, Für dich am PC, PC-17, 0d, VIBE4, RC5), docs/DECISION_LOG.md.

## 2026-11-28 — owner: UI v2 from Figma, static skins uploaded (CM2-VIBE4 in 7 sub-plans)
Source: owner chat 2026-11-28 late evening (German), relayed by the parallel "Basechat" session, quotes translated by that session. OWNER DECIDED. Partly supersedes "owner: full UI redesign in cream/beige, built by the Basechat session" (above; marked there).
- The owner rejected the calm v1 mockup: "looks like an app / Claude Desktop, should be more Roblox-y, more Christmas decoration, garlands, snow on the edges, every window like a window with snow on top".
- The owner approved v2 in Figma (file `tdqR6YjMoXikKkTFAGLCb7`): "perfect, a masterpiece", and decided: "everything that doesn't need to move goes in directly from Figma, the rest rebuilt in the same look, in very high quality".
- So: static skins (54 PNGs at 4x) come from that Figma file and are uploaded as Decals through Open Cloud to the `CM2_ART_CREATOR` account (asset creation only; no publication, no paid product). Text, numbers and layout stay code through `UiTheme`/`UiKit`; image IDs in one shared module `UiAssets.lua` building `rbxassetid://` from numbers (`ui_scan` 0); a pending, rejected or unloaded image falls back to a text label. Provenance (Figma file link) in `assets/ui/README.md`. Adobe Firefly and AI image services stay dropped; "no Swarve pack in the game" stays.
- CM2-VIBE4 runs as 7 sub-plans in order a→g in branch `ui/vibe4` (Basechat worktree): 4a (done in the branch, `87a1adf`), 4b Figma PNGs + Open Cloud upload + `UiAssets.lua`, 4c v2 palette, FredokaOne, chunky buttons, 4d festive windows (wood frame, snow cap, garland, title plaque, cranberry close), 4e HUD (status sign, rail tiles, reminder cards, toast), 4f stocking and break-area bars, 4g Lot Manager tabs, Supplier, cart, tutorial. Ownership, merge and RC5 rules of the entry above stay.
- Files: docs/CLAUDE_BACKLOG.md (VIBE4), docs/DECISION_LOG.md.

## 2026-11-28 — CM2-VIBE3 greenery art (engineering)
- Plan `docs/archive/plans/CM2-VIBE3.md`, tier MODEL, quality B. Paths and seeds: `Environment/BushA` (1301), `BushB` (1302), `BushC` (1303), `GrassTuftA` (1304), `GrassTuftB` (1305), `Stump` (1306); bushes share `assets/art/source/Environment/greenery_common.py` (`lobe()`, icosphere from `map_common`). New PROVISIONAL palette keys (SmoothPlastic): `BushGreen` 70,138,64, `BushGreenShade` 44,98,48, `GrassDry` 156,150,86; no existing value changed.
- Naming: bush sizes A/B/C (large to small), tufts A (green, tall) and B (dry, low and wide). Reuse check: `Props/WoodStack` (a pile) and `Environment/RockCluster` are no stump, so `Stump` is built new.
- Round changes (modeler): bushes snow_nz 0.75 -> 0.82 (plan range 0.7-0.85; less snow so they read green first, not as snowy rocks). Stump: root flares at azimuth 30/150/270 (0/120/240 turned 30 degrees so none runs into the log), tilt 60 -> 68 degrees from straight down, base z 0.24, r 0.25 -> 0.28 and spun 45 degrees about their axis so a ridge runs on top; the top disc's bevel 0.03 is limited to its 90-degree rim edges (angle limit 60 degrees; full bevel gave 286 > 260 tris); log snow cap bottom z 0.6 -> 0.53 so it rests on the hexagon ridge without a gap. Tufts: blade height clamped so ring radius + h sin t stays inside the footprint (A 0.78, B 0.88); tilted blade bases dip to bbox min z -0.11 (A) and -0.14 (B) instead of -0.1 (buried, invisible).

## 2026-11-28 — CM2-VIBE2 forest wall (engineering)
- Plan `docs/archive/plans/CM2-VIBE2.md`. Accepted deviations (orchestrator): map triangle cap 290,000 (VIBE2 measures 285,540 with 533 models and 1,794 MeshParts), foreground trees at the approach road, square side and north-east (the plot fronts have no free space), sight-line check as straight-on projections (largest gap 1.89 < 2.0), fir width bound 8.82 for VIBE5 (`ForestFir.w x 1.7 <= 15`).
- Own decisions (minor): local `RESERVE_ROWS`, far-zone `FAR_SCALES` 1.45/1.6/1.75 (also rocks), zone order with BK_N/BK_S, an extra `MapLayout.sightGap` test, test helpers, rounded RGB compare in step 57. New palette key `LotStraw` (206,172,116, Sand), PROVISIONAL.

## 2026-11-28 — CM2-VIBE3W greenery and string lights (engineering)
- Plan `docs/archive/plans/CM2-VIBE3W.md`. Contract changes to the CM2-VIBE3 placement contract (MODEL_INTEGRATION "Greenery (CM2-VIBE3)"): (1) the two front `BB` slots at u +-12.2 hit the car-park lamps (+-13.5, d 30.5) and the walk band, so they become `TA` at +-11.4 (lot slots 05 and 06); (2) two left-run slots are added (BB -42.4,-12 and TA -42.1,-16): 16 slots per lot, 14 -> 16 pieces; Amendment 1 moves every left-run edge to x -41.3 (0.7 from the `fenceBoxes` Left box), x only: 11 BB -42.4, 12 TA -42.1, 13 BC -42.1, 14 TB -42.2, 15 BB -42.4, 16 TA -42.1; (3) the lot slots live in the plot (`LotArt.GREENERY`, model `LotGreenery`), not in `MapLayout`: the front run lies inside the `Cars` keep-out (step 56 (c)); (4) tree clearance: centre >= 1.5 from ForestFir, ClusterA/B and dressing firs, every other non-mountain piece footprint >= 1.0.
- Roadside greenery: `MapLayout.GREENERY` (26 north entries, 52 pieces, group "Greenery", ids `Green_%02d_N/S`), appended after the infrastructure and not in the generation boxes (the planner checked keep-out >= 3, pieces >= 1.0, forest >= 0.5). Map 585 models / 292,980 triangles / 1,886 MeshParts; per lot 16 / 2,540 / 28; world 681 / 308,220 / 2,054.
- New caps (replace the backlog's 290,000 / 2,400): **<= 310,000 triangles, <= 2,100 MeshParts, <= 700 models** (VIBE2 285,540 + greenery 22,680; MeshParts stay at VIBE2's 2,100). CM2-VIBE5 must re-plan the cap if its trees add triangles.
- String lights (PROVISIONAL, `GameConfig.StringLights`, `DayCycle.NightGlowTag` / `StringLight`, palette keys `BulbWarm/Amber/Red/Green`): ball bulbs of 0.28 on the fence top rails (5 per rail, 1.2 apart, y 4.10; art branch only) and 13 on the gate beam (y 12.46); `NightGlow` tag, `DayNight.client.lua` switches the material to Neon at night; 2 PointLights per fenced lot (middle bulb of FrontLeft and FrontRight). Bulbs never collide or cast shadows.
- Playtest step rules: step 61 adds `#LitRuns` lights per plot whose `LotFence` holds `StringLights`; step 59 checks every bulb against the fence boxes at levels 0-6; step 66 checks `LotGreenery`, both `StringLights` and the tuft collision rule; step 56 adds Greenery to the no-shadow list.

## 2026-11-28 — CM2-VIBE5 batch B1 forest and village tree art (engineering)
- Plan `docs/plans/CM2-VIBE5.md` incl. Amendment 1, tier MODEL. Palette keys (PROVISIONAL, SmoothPlastic): `ForestNeedle` 38,122,62, `ForestNeedleShade` 24,88,48, `NeedleLushDeep` 30,110,76, `NeedleLushDeepShade` 18,76,54; the other lush keys come with B2 and B3. New builders: `map_common.lush_fir` (8 tiers on one envelope cone, `flat_y_tiers`), `open_frustum`; `tree_common.star_cone(cap_top=True)` default unchanged.
- Fallbacks used (Amendment 1 step 1): ForestClusterA fir 5 took fallback (a), R 3.0 -> 2.83, plus `flat_y_tiers=2` (the flat +-Y twist alone moved a rim corner to -X and W to 22.00 > 21.86). ForestClusterB fir 3 needed `flat_y_tiers=2` only (R 2.8 stays).
- Round values (modeler, inside the plan's fix ranges): top-tier snow tip starts at f 0.55 (Amendment 1); lower-tier snow band starts at 0.65 x s (range 0.35-0.65). ForestFir `asset.json` was reset to version 3 after the upload tool bumped it; no extra upload.
- Measured (`report.json`): ForestFir 221/240 tris, 3 MP, 8.75 x 8.67 x 16.0; ClusterA 950/1000, 4 MP, 21.83 x 20.23 x 28.0; ClusterB 698/700, 4 MP, 14.08 x 13.11 x 20.0; VillageTree 2,598/4,000, 10 MP, 29.89 x 29.89 x 48.0. Heights, pivots, colliders, attachments and part names unchanged; world totals unchanged (budgets).

## 2026-11-28 — CM2-VIBE5 batch B2 sale tree art (engineering)
- Plan `docs/plans/CM2-VIBE5.md` incl. Amendment 1, tier MODEL. Twelve sale trees rebuilt with the B2 `tree_common.build` (asset.json v3, re-uploaded); palette keys (PROVISIONAL, SmoothPlastic) `NeedleLushGreen` 46,136,72, `NeedleLushSage` 80,142,106, `NeedleLushBlue` 84,136,160, each with a `Shade` key. B3 specials not rebuilt (prepared settings in the build code only).
- Visual tuning against the plan values after the render rounds (green-dominant read kept as the intent): (1) FrasierFir Small uses p = 7 through a per-size `p_size` override (budget fallback; Medium and Large p = 8); (2) `SNOW_OVER` 0.03 instead of 0.10 (the upper bands read white otherwise); (3) DouglasFir snow 0.27 instead of 0.45 (the drooping points pulled the bands down); (4) NobleFir trunk height stays at the default instead of 0.85 x H (the trunk poked through the top tier).
- Measured triangles (S/M/L): DouglasFir 638/708/778, FrasierFir 714/904/996, NobleFir 506/560/614, BlueSpruce 770/856/942 (bounds 800/1000/1200); all 7 MeshParts or fewer, sizes inside +-10 %, pivots, colliders, `TreeBase` attachment and part names unchanged.

## 2026-11-28 — CM2-VIBE5 batch B3 special tree art (engineering)
- Plan `docs/plans/CM2-VIBE5.md` incl. Amendment 1, tier MODEL. `Trees/FrostcrownFir/Large` and `Trees/HollyberrySpruce/Large` rebuilt with the B2 `tree_common.build` (10 tiers, asset.json v3, re-uploaded); palette keys (PROVISIONAL, SmoothPlastic) `NeedleLushSilver` 150,200,192 / `NeedleLushSilverShade` 100,152,150 and `NeedleLushHolly` 26,114,62 / `NeedleLushHollyShade` 16,80,44 as planned.
- Visual tuning against the plan values (3 render rounds, green/blue-dominant read kept as the intent, as in B2): FrostcrownFir snow 0.24 instead of 0.60 (with droop 0.10 and the frost undersides the tree read white-dominant); HollyberrySpruce snow 0.32 instead of 0.40 (striped bands hid the berries). No budget fallback needed (p and tiers as planned).
- Measured (`report.json`): FrostcrownFir 1,158/1,600 tris, 7 MP, 6.41 x 6.50 x 10.4; HollyberrySpruce 1,542/1,600 tris, 6 MP, 6.52 x 6.51 x 10.4 (W/L unchanged from v2; heights exact). Pivots, collider `Tree` 3.63 x 10.4 x 3.63, `TreeBase` and part names unchanged.

## 2026-11-28 — CM2-RC5FIX Studio FPS vs server work (engineering)
- Plan `docs/archive/plans/CM2-RC5FIX.md` Amendment 1 (replaces rows P0-P3, B1 and B2). Phase A readings (HEAD `dda1f6a`): server physics 2.7-4.5 ms + heartbeat 0.7-1.6 ms per frame in every run; idle FPS alone swings 43.8-56.8 and load min FPS follows idle min (0.87-0.98); the worst windows are spikes (72-395 ms, mostly window 1); client FPS 11-14 in every run (Studio client cap near 15 FPS, known since 2026-11-25); M1 (3D rendering off) BLOCKED; no hide (Shadows, Effects, StringLights, Greenery, Forest) is a clear win. Cause: Studio's shared server/client process, not vibe-pass server work; no look, art or budget change.
- C1: soak `03a NPC_LOAD` gates on server frame work, not Studio FPS: `StudioTestService.serverWorkOk(windows)` (pure) takes the worst window's `physicsMs + heartbeatMs`; false when a reading is -1 or worst > 16 ms (performance skill target). `npcLoadTest` adds `serverWorstMs`, `serverOk`; 03a drops `minFps >= 55` and reports min/mean FPS without gating them (owner 2026-11-25: FPS is no gate; the client check is device check B5.5).
- C2: route probe vibeHits 0; the only hits were `CarPark_Lamp_1/2.Post` on Plot_01 (pre-vibe). `ParkingWorld` puts every BasePart of `CarPark_Sign` and `CarPark_Lamp_<k>` into `LotStructure` (CustomerNpc passes, players still collide; contrary to CM2-PARK); the drive slabs stay in Default.
- C3: step 41 queue gap check `gap >= 3` -> `gap >= 2.5` (slots 3.5 apart, readings 2.97/3.0/3.1, NPCs never collide with each other; 2.5 still clears a scaled R15 body of about 2.2).
- D4: step 37 PASS x3 in Phase A, so the RC5 "visit:3 vanished before WaitingAtCar" is recorded as a flake with these readings; no step 37 code change (the 37d snap flake stays CM2-NPCSNAP).
- No comparison run against `a8c8ef3`: the Studio client is capped near 15 FPS on both builds, so it cannot separate a client regression from noise. If devices show low FPS, the first lever is `Lighting.Technology` "ShadowMap" (not in this task).

## 2026-11-29 — Hub listing: experience name, promo text, translations, icon (owner)
Relayed by the parallel UI session, which made the Hub changes with the owner's OK and verified them via the API. Marketing text only; no code, no product, no publication.
- Experience name (English source): "Sell Christmas Trees [1st Advent Special]". Translations: de "Weihnachtsbäume verkaufen [1. Advent Special]", fr "Vends des sapins de Noël [Spécial 1er Avent]", es "Vende árboles de Navidad [Especial 1.er Adviento]", pt "Venda árvores de Natal [Especial 1º Advento]". The in-game title stays "Christmas Tree Village" (PRODUCT_SPEC).
- Promotional text (Hub maximum 25 characters): "🎄 Sell trees, get rich!".
- Description: the de/fr/es/pt translations were rewritten by hand (du/tu form, errors fixed); the English source is unchanged (705 characters).
- Icon: the owner chose a new square icon, prepared locally as `assets/marketing/icon_symbol_512.png` (not committed). The owner uploads it; OPEN until uploaded (RELEASE_CHECKLIST B5.3b). Thumbnail: the owner keeps the current one.
- No new tasks (owner: "Nach rc6 keine neuen aufgaben").

## 2026-11-29 — Released; owner: one Studio experience, releases are published from it
Relayed by the parallel UI session ("Basechat"), which did the publish steps on the owner's instruction.
- **Released 2026-11-29 ~01:30.** RC7 `8033c74` (`release.project.json` build, `[ART] 67/0/0`, no test code) published via Open Cloud to place 92354134900807 as versionNumber 320 (HTTP 200). Owner: "make it public right away": Creator Hub → Manage audience → "Publish on Roblox"; the game is public for players 16+. Access under 16 needs 100 engaged players or a 1,000-Robux fee; the fee was **not** paid (paid action, owner only).
- API key "CM2 Place Publish" (scope `universe-places:write`, this experience only, expires 2026-12-29) was created on the owner's instruction; the local key file is deleted. **Owner step:** delete the key in the Hub.
- Side effect: an accidental second private experience (universe 10779671861) was created while publishing from Studio. **Owner step:** archive it.
- **Owner rule (chat, verbatim):** "Sie wieder mit Release-Dateien. Wir haben immer genau eine Studio-Experience und die releasen wir auch neu." Meaning: no separate release files, release builds or worktrees any more. There is exactly one Studio experience (place 92354134900807); every release is published from it. Supersedes the worktree and release-file rules of 2026-11-28 ("Go/No-Go", last bullet), `RELEASE_CHECKLIST.md` B6 (old step 1) and `docs/TEST_PLAN.md` section 6, first line ("never from `default.project.json`"; that line is stale until TEST_PLAN is next edited).
- **Finding (planner, code reading at `cacb8f3`; not a live test):** the test code that `default.project.json` adds is inert on live servers. (1) `ServerStorage.UnitTest` (`tests/studio`) holds only `.lua` files, i.e. ModuleScripts (no `.server.lua`/`.client.lua`); ModuleScripts run only when required, ServerStorage never replicates to clients, and the only requirer is `commands.runPlaytest` in `StudioTestService.lua:1510` (plus `RunUnitTest`, run by hand in Studio). (2) `StudioTestService` is required only inside `if RunService:IsStudio()` (`main.server.lua:1279-1320`); no other file requires it, so on a live server the `StudioTestHook` BindableFunction (`StudioTestService.lua:99-100`, `:1535`) is never created. (3) The client `StudioUiHook` (`UiKit.lua:2431`) and the `[BREAK]` traces (`BreakAreaMode.lua:130`) are behind `IsStudio()` too. (4) The service test setters ("Studio test instrument only") exist in both projects and are reachable only through the hook. No code change is needed; no backlog task is added.
- **Procedure:** publish the one place after a fresh `rojo serve default.project.json` sync and the checks in `RELEASE_CHECKLIST.md` B6b. Not used: syncing `release.project.json` into the place and back. Its `ServerStorage` node has no `$path`, so Rojo keeps unknown children and `UnitTest` would stay anyway; the double switch adds risk and no safety. `release.project.json` is no longer a publish source.
- **Known risk (not a live-code issue):** `ChristmasMarket2_CompanyState_v1`, `_Profiles_v2`, `_Purchases_v1` and `_Invites_v1` are shared by Studio and live (B2). Studio playtests on the owner's account now write the owner's live profile next to real players' data. For now: delete test saves; a Studio-only store suffix would be a tier L save task and is not filed (owner: no new tasks except for inertness).
- **Update 2026-11-29 (owner chat "wir löschen jetzt beide ... dass es nicht mehr öffentlich ist", relayed by the parallel UI session, verified via API):** BOTH experiences were set to PRIVATE ("Spiel testen"): the main experience (universe 10777859950, version 320 = RC7 `8033c74`) and the accidental duplicate (universe 10779671861, created by Studio "Publish As" under a group). Nothing was archived or deleted; reversible at any time via Manage audience → Manage access → Public. The owner step "archive the duplicate" stays open but optional.
- **LAUNCHED 2026-11-29 (relayed by the parallel UI session, verified via API):** the owner made the main experience (universe 10777859950) PUBLIC again himself, for players 16+; the live version is 320 = RC7 `8033c74`. The accidental duplicate (universe 10779671861) stays PRIVATE. The new icon (character with a tree on a wooden cross stand) and 2 thumbnails are publicly visible (thumbnails API: 2x Completed with real images, no placeholders), so RELEASE_CHECKLIST B5.3b is done. This supersedes the "paused" status of the update above. Open owner steps (B7): delete the API key "CM2 Place Publish", archive the private duplicate (optional), set devices (B5.5), decide on access under 16. The one-experience rule and the inertness finding above stay as stated.

## 2026-11-29 — owner: repo cleanup first, then first-session onboarding overhaul
Owner chat (German), after the launch; OWNER DECIDED. PRODUCT_SPEC top bullet "Cleanup, then first-session onboarding"; backlog launch item 0e (ahead of every open item).
- **Ad campaign (fact, booked and paid by the owner; no money action for agents):** the owner bought 3.15 ad credits and booked an Ads Manager campaign: goal "Qualify for Roblox Kids and Select", audience All Players, 3.15 credits lifetime, 2 days, Fri 2026-12-04 12:00 PT = 21:00 CET to Sun 2026-12-06 21:00 CET. The game is 16+ only today; Kids and Select need 250 Highly Engaged Players in 60 days. The first-session work exists to turn ad visitors into returning players.
- **A. Repo cleanup first** ("das komplette Repo aufräumen und alles Alte löschen, dass da mal wieder Ordnung drin ist"). Owner answers: delete the untracked Codex setup (`.agents/`, `.codex/`, `AGENTS.md`; "we only use what Claude Code works in"); keep the tests (`tests/` and `StudioTestService`; they run only in Studio, never live, see "Released" above), which resolves the earlier "delete the test scripts" wish. Scope (CM2-CLEAN1): merged branches (local and origin) and the two `.claude/worktrees` worktrees; ignored local leftovers; `marketing/` (our own icon and thumbnail art) into `assets/marketing/`; finished plans into `docs/archive/plans/`; docs no agent or skill file references any more into `docs/archive/` (`IMPLEMENTATION_PLAN.md` stays, CLAUDE.md names it); `assets/third_party/poly_pizza` and `assets/third_party/swarve-essential-ui` removed (git history keeps them; supersedes the 2026-11-26 sentence that kept the Swarve licence record here for the template repo, which is a separate repo); a CM2-SLIM run. Then CM2-CLEAN2: dead code and stale config, no behaviour change, the `UiSkins` text fallback stays.
- **B. First-session onboarding overhaul, all items "sofort rein".** Owner idea: today a joining player drops onto the ground, then picks a save, then a plot; instead the camera hovers over the village from join through save and plot choice, and the character appears only then at the own lot. Accepted ideas: (1) hands-on first: starter trees in the bay, carry, place and sell one before the Lot Manager opens, ordering taught afterwards; (2) no idle time the first time: instant first delivery, first customer already waiting; (3) glowing ground trail to the tutorial target; (4) big first sale: coin burst, ka-ching, rolling cash counter, short confetti or snow; (5) spawn at the own lot facing it (merged with the aerial idea); (6) a visible next goal with progress bar in the HUD; (7) a first unlock or reward in the first 3-5 minutes; (8) other players visible (village leaderboard or signs over other lots); (9) a reason to return at session end (next Advent door, daily reward day 2 preview); (10) welcome-back screen; (11) Roblox experience-notification opt-in, official APIs only; (12) cosmetic, server-validated, once-per-player welcome gift for ad joiners via `GetJoinData().LaunchData`; (13) Roblox `AnalyticsService` onboarding-funnel events for every tutorial step and first-session milestone.
- **Planner rulings (technical, within the owner's scope):** (10) the economy has no offline earnings (PRODUCT_SPEC "no offline progress", GAME_DESIGN "no offline income"), so the welcome-back screen shows what is waiting (Advent door, daily reward, quest board, stock in the bay, the next goal) and pays nothing. (1, 2) apply only to a save's first session (tutorial not done); returning saves keep today's delivery time (`GameConfig.DeliverySeconds` 30) and customer flow. Starter stock, instant delivery, early rewards and the ad gift touch saves or money, so those tasks are tier L. Funnel analytics comes first so the ad window produces data. (11) sending a notification needs a Creator Hub notification string and an Open Cloud key, which only the owner can create; ONB5 ships the opt-in prompt, and sending waits for that owner input. (12) whether the booked campaign carries launch data is checked in ONB6's plan; if it carries none, the gift's trigger is an owner decision recorded there.
- **Deadline:** ONB1, ONB2, ONB3, ONB3B and ONB6, then release candidate CM2-RC8, should be live before Fri 2026-12-04 21:00 CET; the owner publishes from the one Studio place (rule "Released" above). What misses the date ships later.

## 2026-11-29 — owner: Opus agents work at medium effort (workflow)
- Owner (chat): "alle Agenten, die mit Opus arbeiten, sollen ab jetzt auf medium arbeiten". Applies to `planner-high` and `implementer-opus` (were high) and the `cm2-plan` skill (the planning chat); `planner` and `modeler` were already medium. Sonnet agents unchanged (`implementer-high` and `reviewer` stay high). Files: `.claude/agents/{planner-high,implementer-opus}.md`, `.claude/skills/{cm2-plan,cm2-task}/SKILL.md`, `CLAUDE.md`, `docs/plans/TEMPLATE.md`, `.claude/hooks/route-prompt.js`. The template repo got the same change.

## 2026-11-30 — owner: token usage — agent tool lists and planner reading budget
- Owner decision (chat: reduce token usage). `.claude/agents/playtester.md`: `disallowedTools` replaced by `tools: Read, Grep, Glob, Bash, ToolSearch, mcp__Roblox_Studio` (it no longer inherits every app plugin and connector tool). `.claude/agents/modeler.md`: `disallowedTools: Agent` replaced by `tools: Read, Write, Edit, Glob, Grep, Bash, ToolSearch, mcp__Roblox_Studio`. `.claude/agents/planner.md` rule 2: added a "Reading budget" sentence (`planner-high` inherits planner rules).
- **Check on the first playtester run after this:** the Roblox_Studio tools must still load via ToolSearch. If not, revert `playtester.md` to the old line `disallowedTools: Edit, Write, NotebookEdit, Agent`.

## 2026-11-30 — owner: hasseln runs each task in a fresh session
- Owner decision (chat: when a task is done, automatically start a new session with a new context window and continue there). Previous rule: one session ran the whole backlog loop. New rule (`.claude/skills/hasseln/SKILL.md`, rules and step 3): the hasseln chat is only the dispatcher and starts one fresh Sonnet session per task through `start_session` (`context` fresh, no worktree, never parallel), ends its turn, and the `side-sessions-event` wakes it; it checks the result in git. Before each task it checks `get_usage`; at 75 % weekly (all models) it starts nothing new and ends the run ("Wochenlimit"). Fallback: if the app refuses to start a session, that task runs inline as before. Applies to both repos.

## 2026-11-30 — owner: kid-simple UI (highest priority)
Owner chat (German); OWNER DECIDED: "viel zu viel Information in der UI … man weiß gar nicht, wie der Aufbau ist … fängt schon beim Start an, wo man sich einen Account erstellen muss … mit dem Code … überall viel zu viel Text und Erklärung, z. B. bei den Bäumen … so tun, als ob es für 5-jährige Kinder ist. Die müssen es verstehen." PRODUCT_SPEC top bullet "Kid-simple UI" (supersedes conflicting wording elsewhere); backlog launch item 0f, ahead of every open item incl. the vibe tasks and CM2-ONB2+.
- **Rules (planner, binding; numbers PROVISIONAL):** (1) pictures before words; label ≤ 3 words, hint ≤ 6, error ≤ 8; no paragraphs in normal play. (2) One thing at a time; details only on tap ("i" or long-press). (3) Start in at most 2 taps: first-time players get an automatic solo save and tap one highlighted free lot (or get the nearest free lot after a few seconds); save list, renaming, co-op sizes and invite codes stay behind "Saves"; "Join friend" is one big separate button with a number pad. (4) HUD default: cash, day/time, one next goal; secondary rail buttons fold into "More"; status sign shows company, cash, day, details on tap. (5) Tree rows: picture + one price for the chosen size + big −/+; S/M/L picture tabs; demand as a coloured arrow icon; no stock/refresh/sell-back prose by default. (6) Tutorial steps and toasts ≤ 5 words plus arrow/trail; short errors with an icon. (7) All player text through `Localization.lua` keys (en + de), shortened in place; a text-length check enforces the limits for HUD and panel keys, with a short allow-list for error and legal text.
- **Planner rulings (minor gameplay, within the owner's scope):** a returning player with saves resumes the last-played save automatically (switch via "Saves"); teleport joins ("Being played by X – Join"), teammate joins and "server full" keep working; ONB2 keeps only its aerial-camera and spawn part and shows the lot tap instead of the SavePicker for first-time players; ONB4's goal card is the HUD's "one next goal" (KID2 reserves its slot).
- **Order:** CM2-ONB1 finishes first only because its code is already in the working tree (Studio test and commit); then CM2-KID1 (start flow, L) → CM2-KID2 (HUD, rail, status sign, M) → CM2-KID3 (panels and text diet, M); then ONB2 … of item 0e and the vibe items. RC8 takes what of 0f and 0e is done by Thu 2026-12-03.

## 2026-11-30 — owner: read the project docs in Obsidian (docs/ as vault)
- Owner decision (chat). The owner opens `docs/` as an Obsidian vault. Added `docs/HOME.md` (German start page linking every docs file), `docs/.obsidian/app.json` (markdown links, relative paths, `archive/` excluded from search and graph) and `.gitignore` entries that keep only `app.json` from `docs/.obsidian/` (the per-user workspace stays local).
- The Ideaverse Lite vault content is NOT copied into this public repo. Obsidian edits count for agents only after a commit; the owner tells Claude in chat.
