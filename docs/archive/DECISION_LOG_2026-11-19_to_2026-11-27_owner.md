# Decision log owner entries 2026-11-19 to 2026-11-27 (CM2-SLIM run 13, 2026-12-02), moved unchanged and in order; they stay binding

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

