# Decision log and repository sync policy
Updated: 2026-11-19
Archive (CM2-SLIM run 3, 2026-11-27): engineering entries of 2026-11-24..2026-11-25 (CM2-UVF8, 13a/13b, 14, 10a/b/c, SALE1, line 14 timing rule) and two superseded owner entries (Swarve UI pack) moved unchanged to `docs/archive/DECISION_LOG_2026-11-24_to_2026-11-25.md`; they stay binding. Archive (CM2-SLIM3, 2026-11-25): entries of 2026-11-19..2026-11-23 that are not owner entries moved unchanged to `docs/archive/DECISION_LOG_2026-11-19_to_2026-11-23.md`; they stay binding. Grep `docs/archive/DECISION_LOG_*.md` too. Archive (CM2-SLIM run 4, 2026-11-28): engineering entries of 2026-11-26 (SALE2, G12b, 12W, PP, ASSETWARN, 13W, G11) moved unchanged to `docs/archive/DECISION_LOG_2026-11-26.md`; they stay binding. Archive (planner, 2026-11-28): the 2026-11-25 entries "Swarve Studios licence received" and "decision-log archive window" (planner) moved unchanged to `docs/archive/DECISION_LOG_2026-11-25.md`; they stay binding. Archive (planner, 2026-11-28): engineering entries of 2026-11-27 (CM2-SUP, CM2-GATE, CM2-A1, CM2-GATEW, CM2-45) moved unchanged to `docs/archive/DECISION_LOG_2026-11-27.md`; they stay binding. Archive (planner, 2026-11-28 late evening): engineering entries "CM2-10D map dressing art" and "CM2-10I village infrastructure art" moved unchanged to `docs/archive/DECISION_LOG_2026-11-28.md`; they stay binding. Archive (CM2-SLIM, 2026-11-30): non-owner entries of 2026-11-27..2026-11-28 (CM2-UI1, UI2 and UI3M deviations, CM2-10IW, CM2-47, LOTLAY, PARK, MUSIC, VIBE2, VIBE3, VIBE3W, VIBE5 B1-B3, RC5FIX) moved unchanged to `docs/archive/DECISION_LOG_2026-11-27_to_2026-11-28.md`; they stay binding. Archive (CM2-SLIM run 13, 2026-12-02): owner entries of 2026-11-19..2026-11-27 (from "owner changes delivery roles" to "usage improvements") moved unchanged to `docs/archive/DECISION_LOG_2026-11-19_to_2026-11-27_owner.md`; they stay binding.

Archive (CM2-SLIM run 9, 2026-12-01): three superseded RC owner entries of 2026-11-28 (pre-launch UI, lot layout and parking tiers / RC `debc1cb`; UI clipping, background music, RC3 / `ce265b6`; snow, hide HUD, recent orders, RC4 / `f181bb9`) in `docs/archive/DECISION_LOG_2026-11-28_RC_superseded.md`; only the release-candidate verdicts are superseded, the rest (parking ladder and save migration, lot layout, UI clipping rule, music source rule, snow/hide-HUD/orders scope) stays binding like every archived entry. Archive (CM2-SLIM run 10, 2026-12-01): the owner entry "full UI redesign in cream/beige" (partly superseded) moved unchanged to `docs/archive/DECISION_LOG_2026-11-28_cream_UI_superseded.md` with a pointer; it stays binding.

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

## 2026-11-19 to 2026-11-27 owner entries (archived, CM2-SLIM run 13)
Moved unchanged and in order to `docs/archive/DECISION_LOG_2026-11-19_to_2026-11-27_owner.md`; they stay binding. Headings: delivery roles, hasseln without stopping, token budget, push every commit, faster pipeline, keep files small, modeler in Blender, cm2-modeling skill, UI redesign last, reviewer on Sonnet, playtester on Haiku, planner by tier, own UI look, Robux products (PC-8), CM2-SLIM, plot picker, drop PC-9, compact UI on phone, PassCashX2, supplier orders (CM2-SUP), version 2 features, vehicle art, faster work/less usage, own polished UI, launch on the 1st Advent, usage improvements.

## 2026-11-28 to 2026-11-29 owner entries (archived, CM2-SLIM run 15)
Moved unchanged and in order to `docs/archive/DECISION_LOG_2026-11-28_to_2026-11-29_owner.md`; they stay binding. Headings: 2026-11-28 — owner: Go/No-Go: launch 2026-11-29, reduced scope; 2026-11-28 — owner: vibe pass before the launch (light, forest, greenery, trees, UI art); RC5; 2026-11-28 — owner: UI v2 from Figma, static skins uploaded (CM2-VIBE4 in 7 sub-plans); 2026-11-29 — Hub listing: experience name, promo text, translations, icon (owner); 2026-11-29 — Released; owner: one Studio experience, releases are published from it.

## 2026-11-29 to 2026-12-01 owner entries (archived, CM2-SLIM run 17)
Moved unchanged and in order to `docs/archive/DECISION_LOG_2026-11-29_to_2026-12-01_owner.md`; they stay binding. Headings: 2026-11-29 — owner: repo cleanup first, then first-session onboarding overhaul; 2026-11-29 — owner: Opus agents work at medium effort; 2026-11-30 — owner: token usage — agent tool lists and planner reading budget; 2026-11-30 — owner: hasseln runs each task in a fresh session; 2026-11-30 — owner: kid-simple UI; 2026-11-30 — owner: lot computer instead of "More"; 2026-11-30 — owner: rail panel, garland, daily reward on load; 2026-11-30 — owner: read the project docs in Obsidian; 2026-11-30 — owner: tree netting machine; 2026-11-30 — owner: 20 decorations and a hot chocolate vending machine; 2026-11-30 — owner: HQ radio picks the music; 2026-11-30 — owner: parallel art lane in hasseln; 2026-11-30 — owner: join flow, lot first, then save; 2026-11-30 — owner: UI structure follows the reference, art stays our own; 2026-12-01 — owner: UI v3 HTML mockup approved; 2026-12-01 — owner: HQ art upgrade, modeler on high effort

## 2026-12-02 owner entries (archived, CM2-SLIM run 18)
Moved unchanged and in order to `docs/archive/DECISION_LOG_2026-12-02_owner.md`; they stay binding (the "release plan: RC8, RC9" and "RC8 without G18S" verdicts are superseded by "one release before the ad" below, the rest binds). Headings: 2026-12-02 — owner: HUD at half size, placement bar fixes, illustrated bar icons; 2026-12-02 — owner: centred windows, HUD anchors, Batch 5 art (Advent, Event, lot computer); 2026-12-02 — owner: welcome-gift trigger for ad joiners (PC-27 = A); 2026-12-02 — owner: break area art upgrade (CM2-BREAKART); 2026-12-02 — owner: Lot Manager tabs in the Tree Supplier style (CM2-LMSTYLE); 2026-12-02 — owner: remove the "Layout" action tile (CM2-NOLAYOUT); 2026-12-02 — owner: RC8 without G18S; 2026-12-02 — owner: release plan: RC8, RC9 on the 2nd Advent, December scope by 12-13.

## 2026-12-02 engineering entries (archived, CM2-SLIM run 18)
Moved unchanged and in order to `docs/archive/DECISION_LOG_2026-12-02.md`; they stay binding. Headings: 2026-12-02 — CM2-G18 (engineering); 2026-12-02 — CM2-UIHALF planner ruling R1 (phone limit); 2026-12-02 — planner: 2nd Advent event content (CM2-45b).

## 2026-12-02 — owner: one release before the ad (Sun 2026-12-06), ad moved to 12-06 to 12-10
- Owner (relayed by the base chat, verbatim): „Die ultimative Version, also quasi die fertige Version, muss vor der Werbung fertig werden.“ / „Wir gehen auf Sonntag.“ / „dann lass uns auf 4 kalendertage einigen“ / on the weekly limit: „wir werden das wöchentliche Limit Donnerstagabend oder spätestens Freitagnachmittag hitten. Und dann haben wir ja noch 100% wöchentliches Limit [Wochenreset] … Dann können wir auch mehrere Tasks auf einmal laufen lassen, wenn es knapp werden sollte.“ OWNER DECIDED; supersedes "release plan: RC8, RC9 on the 2nd Advent, December scope by 12-13" above. Meaning per the base chat:
  - (1) Ad campaign moved (saved in Ads Manager, checked by the base chat): Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET, budget unchanged 20.25 credits; the Fri 2026-12-04 date is gone.
  - (2) Welcome gift (CM2-ONB6) follows the ad: first join from 2026-12-06 20:00 UTC (inclusive, Unix 1796587200) to 2026-12-10 08:00 UTC (exclusive, Unix 1796889600). Task CM2-ONB6WIN (tier L), first in the pick order, mandatory for the release.
  - (3) One big release before the ad, target the whole December scope (Gate C through CM2-50, without `later`/`owner` rows) by Sun 2026-12-06. Code freeze Sun about 12:00 CET, then the Studio full and soak run; the owner publishes by about 17:00 CET. Order by impact on ad players: NET1 → ONB4 → ONB5 → ONB7 → DECO1/DECO3 → NET3/NET4 → the rest. What is not done and green at the freeze stays out and ships after the ad; during the ad only hotfixes, no server restart without need.
  - (4) RC8 as a separate release is dropped; PC-30 (publish RC8) is obsolete (its live checks (1)-(3), (6) move to the Sunday release). The dispatcher hold on CM2-NET1 and CM2-35a ("RC8 published") is lifted; NET1 may go straight to `main`. CM2-RC9 is replaced by CM2-RC10 "Release before the ad".
  - (5) Weekly limit: until Sunday the 95 % cap does not end a run; when the limit is reached the owner triggers the weekly reset himself. If time is short, several code-task sessions may run in parallel, only with disjoint files and distinct save-schema numbers; on a conflict they run one after another.
- Planner (same day): (a) ONB6WIN is the only must-have of CM2-RC10: the ONB6 code is already on `main` and would otherwise grant only for the old window. (b) No Part placeholder goes live: NET1 ships only with the NET2 art (already on `main`); a decoration without its landed model is neither sold nor placeable in the release (DECO1/DECO3 plans set the gate), so the art lane runs DECO2a-c and DECO4a/4b right after DECO3 lands. (c) CM2-45c (3rd Advent content, live from 2026-12-13 00:00 UTC) ships in the release if done by the freeze, else in the first update after the ad ends (Thu 2026-12-10 09:00 CET). (d) Save schema numbers stay reserved as filed: NET1 26, DECO3 27, COCOA1 28; any other task that bumps the schema takes the next free number at plan time (29 on), and two parallel sessions never hold the same number.

## 2026-12-03 — planner: goal ladder rulings (CM2-ONB4)
- (R1) The ladder reads lifetime save state (sales, parking tier, hired staff, lot expansion, HQ level), not events; only `onboarding.goalStep` is stored; no offline income.
- (R2) Rewards are cash only (PROVISIONAL); the early unlock is goal 2, a 2nd parking space ($400, bought with goal 1's $150 plus sales); species are not gated.
- (R3) Saves from before this update skip the goals they already meet at load, without pay; fresh saves start at step 0.
- (R4) Card precedence: ladder goal (collect or in progress) over today's quest line; after the last ladder goal the quest line shows as before.
- (R5) No schema bump; `onboarding.goalStep` is optional and filled by a load-time normalize (a bump to 29 now would land before 27 and 28 exist; old code ignores the unknown key).
- Amendment 2: goal 1 = sell 2 trees for $150 (was 3; step 90 took 280 s with teleporting test code, a real player walks and reads); the card is hidden while a modal is held, by design (kid-simple UI), so the playtest reads it with `goalcard "settle"`.
## 2026-12-03 — planner: return hooks rulings (CM2-ONB5)
- (R1) Client-only and read-only: Advent and daily lines from the existing `Advent*`/`Daily*` player attributes, quests, stock and goal from one `Company.GetSummary`; no action, save field or schema bump (29 stays free).
- (R2) A returning save is `TutorialStep` "Done" or "Skipped"; each card at most once per server session.
- (R3) No pre-leave client hook exists: the "Come back tomorrow!" card opens from the Saves rail button and `GuiService.MenuOpened`.
- (R4) The notification opt-in follows the save's first sale (`FirstSaleAt`), once per session; Roblox's own prompt rules respect declines; no persisted flag.
- (R5) Sending notifications needs an owner-created notification string and an Open Cloud key (PC-32); this task ships only the opt-in prompt.
## 2026-12-03 — planner: other players visible rulings (CM2-ONB7)
- (R1) The lot sign (name, rating, likes) gains an "HQ level N" line; no other sign change.
- (R2) The village list goes on the square as a fifth board `Board_Village` (x 270, z 0, faces the village tree), not on the HUD (phone HUD at its 20 % limit, CM2-UIHALF); it adds 1 model, 1500 triangles, 8 MeshParts to the map budget (map 587 / 275660 / 1860, world 683 / 290900 / 2028; caps unchanged).
- (R3) Value = lifetime revenue, ties by company ID, names only from the filtered `WorldService.lotSignName`; only live companies with a plot; top 5 plus the viewer's "You" row, refreshed every 10 s (PROVISIONAL).
- (R4) No save field, schema bump, remote or DataStore write; `Village` stays out of `Leaderboards.Keys`.
## 2026-12-03 — planner: CM2-DECO1 cash decor shop rulings. R1 an item is on sale only when `GameConfig.DecorShop.Enabled` is true and its model `ArtAssets/Decor/<id>` exists; R2 `Enabled` ships `false` and CM2-DECO3 sets it `true` (nothing sold before it can be placed); R3 an id not on sale is refused as `UnknownItem`; R4 art path `Decor/<id>` and the per-item footprint/height envelope in `GameConfig.DecorShop` (PROVISIONAL) bind DECO2a-c and DECO3; R5 the shop picture is a ViewportFrame of the landed model (no new icon art); R6 the Studio-only command `decorGate` opens/closes/clears the gate for tests (absent from the release build). No schema bump: shop ids join the `decorInventory` whitelist.
## 2026-12-03 — planner: CM2-DECO3 rulings
- R1: placeable only with a known footprint and `Decor/<id>` in ArtAssets (override `decorGate` for tests only); no placeholder goes live.
- R2: footprint = envelope box turned by yaw (45°: halves (hx+hz)·√½; 90° swaps), inside the lot at its level, clear of KeepClear boxes, the netting zone, the break area, trees and other decor.
- R3: customers walk through decor (stand's collision group); players collide with `Collider_Body`; the Light Arch stays solid until a later split.
- R4: a placement id is `"decor:" .. requestId`, so a replay never places twice.
- R5: on load, invalid or no-longer-valid placements go back to the crate (capped at 999); an owned item is never deleted.
- R6: DECO3 sets `GameConfig.DecorShop.Enabled = true` (DECO1 R2). Numbers `MaxPlaced` 40, yaw 45°, ghost distance 4 are PROVISIONAL (CM2-28).
## 2026-12-03 — planner: CM2-NET3 Netter rulings
(1) No schema number: `staff.Netter` and `staffEnergy.Netter` are optional (nil = not hired / full energy); every load fills a missing optional energy with Max, so older saves and older builds keep loading. (2) The Netter carries with its own carrier id -999998 (Lot Worker 0, test holder -999999), so claims stay atomic against players and the Lot Worker (`AlreadyCarried`); it refuses netted orders (`AlreadyNetted`). (3) It releases its order on despawn, on give-up at the machine and when tired before reaching the machine. (4) While a Netter is hired the Lot Worker loads only netted orders. (5) Hire $1,500 PROVISIONAL, one-time, no wages; counts toward the HQ capacity; seat 4, blue beanie; the Employees card reuses the worker icon (no new asset). (6) A replayed hire returns `DuplicateRequest` with the earlier result and debits nothing.
## 2026-12-03 — planner: CM2-NET4 rulings
(R1) The electric sale bonus is `floor(order.salePrice × ElectricSaleBonus)` on the base price, paid once when the order is loaded; the snowstorm, Golden Till and Cash Rush never multiply it. (R2) No schema bump: `progression.electricNetter` (0..1) and the order fields `queuedAt`, `netStartedAt`, `rackOutAt`, `netWaitSeconds` are optional; schema 26 already accepts the stages `queued`/`netting` and the method `electric`. (R3) The machine is a Progression kind (`Progression.BuyElectricNetter { level = 1 }`), reusing idempotency, the Land tab and the world rebuild; errors `AlreadyOwned`, `HqLevelTooLow`, `InsufficientFunds`. (R4) "Take tree" is the existing carry prompt on the output-rack tree; "Drop tree" is the new action `Order.Drop`. (R5) KeepClear `Netting` grows to z 0..10 for the racks, so the staff pickup approach moves from z 9 to z 17. (R6) A lot has at most 4 parking spaces, so Studio queues 4 trees; the 5-tree queue and `BucketFull` are proven headless.
## 2026-12-03 — planner: 3rd and 4th Advent event content (CM2-45c)
- R1: no new decor ids. Advent3 ("Winter Fair", Fair Pack) grants the 5 lower-priced DECO1 market items x3; Advent4 ("Christmas Eve Market", Christmas Eve Pack) grants the 4 premium market items x1. The decor total stays 25 (PC-29: extra decor beyond 25 needs owner OK). All 9 market models are landed (DECO2a-c), so nothing is sold without its model; the CM2-45 schedule test forbids an id in two events and in `Advent.DecorItems`, so only the 9 market ids are free; the Advent calendar ids stay door-exclusive.
- R2 (PROVISIONAL, CM2-28 may retune; this task does not follow later DecorShop price changes): Fair Pack $5,000 (shop value 3 x 3,550 = 10,650), Christmas Eve Pack $8,500 (shop value 17,000), limit 1 each per save; about half the decor-shop value so a pack does not undercut the DECO1 sink.
- R3: Advent4 deviates from the OBSERVED 5x3 shape (4 items x1): only 4 market ids remain and x3 premium would need about $25,000, not reachable in a 1-week window.
- R4: `robuxItems = {}` for both events (no paid products without owner approval; kid-simple, as 45b R3).
- R5: windows Sun 00:00 UTC to the next Sun 00:00 UTC, half-open and chained: Advent3 1797120000 (2026-12-13) to 1797724800 (2026-12-20), Advent4 to 1798329600 (2026-12-27); verified with `date -u`. Advent2's end is Advent3's start. `Event.Buy`, Protocol, save schema and the client panel are unchanged. The DecorShop test now expects the 9 market ids to be event decor (`isDecorItem` true); the `Advent.DecorItems` and `ShopConfig` disjointness checks stay.
## 2026-12-03 — planner: CM2-PEDS rulings
(R1) Deviation from Addendum 3 (a) "no server NPCs": `CreateHumanoidModelFromDescription` is server-only, so the server builds 4 static template rigs once into `ReplicatedStorage.PassersbyTemplates` (anchored root, no collision, no logic, no remote, replicated once). They are not walkers: each client clones and animates its own walkers, so no server walkers, no per-walker replication and no economy effect remain as ruled. (R2) 9 fixed polylines: S1-S4 and N1-N4 on the sidewalks (z -18 and +18, x ranges left over after the keep-out boxes except the road, inflated by 2) and a closed Square loop; 6 walkers by the order `Square, N2, S3, N4, S1, N3, S2, N1, S4`, 3 at quality 1-3; speed 6 and 2-s pauses at path ends; no pathfinding. (R3) Walkers beyond `CullDistance` 300 from the camera are not moved (time still advances). The count at quality 2 and 10 is queued (the MCP cannot set `SavedQualityLevel`).

## 2026-12-03 — planner: CM2-COCOA1 rulings
- R1: the Cocoa Machine is the placement item `CocoaMachine` in `decorPlacements`. Its crate is the save flag `cocoaMachine` (1 when owned and not placed). It is never in `decorInventory` and is not one of the 20 decorations (CM2-35c skips it). It uses one of the 40 placement slots.
- R2: it is on sale only while `GameConfig.CocoaMachine.Enabled` is true and the model `Decor/CocoaMachine` exists (the DECO1 test override wins). Placeable as DECO3 R1. No Part placeholder goes live.
- R3: footprint 4 x 6 x 7 including the standing pad. The customer stands at centre + front·1.5; lot-frame front = (facing·sin yaw, cos yaw).
- R4: one server roll per visit before the tree decision (after the first-customer hold). A buyer (roll < 0.25) walks to the machine, holds a cup for 4 s, then shops as before. Odds, reviews, patience and the queue are unchanged.
- R5: the cup pays a flat $25 to cash and revenue once per visit id. Storm, Golden Till and Cash Rush never multiply it. Nothing is paid if the machine was picked up meanwhile. The cup is dropped on every exit from drinking.
- R6: while the machine is placed, each arrival pass adds rate × 0.10 to a separate extra credit capped at 1. Extra arrivals obey the existing room and parking limits; none while a car is held.
- R7: schema 28 adds `cocoaMachine` (false on migration). A save may have at most one machine placement, and only when owned. Load drops the rest.
- Price $2,500, chance 0.25, cup $25, boost 0.10: PROVISIONAL (CM2-28).

## 2026-12-03 — owner: agents pick the licensed sound IDs (PC-24, PC-28)
Source: owner via the base chat, 2026-12-03 ~10:45: „Die Sounds kann doch auch Claude Code raussuchen also die hasseln Session der schafft das schon“; addendum: „Ich höre die dann an und ändere die dann eventuell selbst“.
- R1: the agents (hasseln, `cm2-task`) pick the Cash, Error and Notice effect IDs (CM2-G18S) and the snowstorm wind loop (CM2-STORMWIND); the owner no longer picks. PC-24 and PC-28 are resolved.
- R2: the licence rule in `docs/AUDIO.md` stays unchanged: `AssetTypeId == 3`, creator Roblox (1), APMOfficial (7462718749) or DistrokidOfficial (7135127272), loads in `PreloadAsync`, nothing bought, provenance recorded in the AUDIO.md table.
- R3 (planner): length limits. Effects keep 0.1–3 s of *played* sound; a longer licensed asset may ship when a clean slice of 0.1–3 s is played through `Sound.PlaybackRegionsEnabled` + `PlaybackRegion` (config `SoundEffects.Regions`). The wind is a loop, so its asset length only costs one-time load, not play time: the StormWind limit is 5–240 s (was 5–120 s); the 2026-12-02 candidates of 140 s and 210 s are eligible. Music tracks are unchanged.
- R4: after the commit, the dispatcher sends the base chat each chosen sound (key, asset ID, creator, length or PlaybackRegion, link `https://create.roblox.com/store/asset/<id>`) so the owner can listen. A later swap: the owner names the new ID in chat and a small S task changes the `GameConfig` value (Studio-only edits are lost on the next Rojo sync).
- R5: if no licensed candidate fits a key, that key ships without sound; PROGRESS says so; no blocker, no new PC entry.

## 2026-12-03 — owner: drop language switch, tree moving and cross-server; two Lot Workers before release
Source: owner via the base chat, 2026-12-03 ~11:00 (speech-to-text): „Sprach Umschalter weg verschiebbare Bäume weg das mit den Servern weg was noch bis Release kommen soll sind noch das man früher mehr Arbeiter einstellen kann das man dann 2 Arbeiter hat die bauen tragen und einbetten und alles“. Confirmed by the owner via the base chat („Ja“): „einbetten“ means „einnetzen“ (net trees).
- R1: dropped, not deferred: CM2-LANG (in-game language switch; launch stays English-only with Roblox auto-translation), CM2-V2-MOVE (move a display tree, removed from the Version 2 list) and CM2-XSERVER (cross-server teammate matchmaking; the in-server "looking for teammates" list stays). Entries moved verbatim to `docs/archive/BACKLOG_DONE_2026-12-03_DROPPED.md`.
- R2: before the release the player can hire more workers earlier, and a lot can have 2 Lot Workers; each Lot Worker does every lot job (unload deliveries, carry, stock, load cars, net trees). New task CM2-STAFF2 (L, after CM2-35a, schema 30 if a bump is needed), picked right after CM2-STORMWIND and CM2-G18S, before CM2-35b/35c; in CM2-RC10 if done by the freeze, else after the ad.
- R3 (planner): the per-HQ `employeeCapacity` numbers it changes turn from OBSERVED into OWNER DECIDED (fidelity rule exception by this decision); hire cost of the 2nd Lot Worker PROVISIONAL; details (Netter role, energy per worker, rest seats) are planner-high rulings in the STAFF2 plan.
- R4 (CM2-STAFF2 plan, planner-high): rulings R1–R9 of docs/plans/CM2-STAFF2.md:
  - R1 the 2nd Lot Worker is its own catalog entry `LotWorker2` (maxCount 1, role key everywhere), not `LotWorker.maxCount = 2`.
  - R2 no schema bump (stays 29): `staff.LotWorker2` and `staffEnergy.LotWorker2` are optional via `Staff.OptionalRoles` (nil = not hired, full energy).
  - R3 hire cost $2,400 PROVISIONAL; no prerequisite (hireable before Lot Worker 1).
  - R4 `employeeCapacity` tier 1 2 → 3, tier 2 3 → 4 (OWNER DECIDED, R3 above); tiers 3 and 4 unchanged.
  - R5 a Lot Worker nets itself when no Netter is hired; while a Netter is hired both Lot Workers load only netted orders.
  - R6 job exclusivity: carrier ID −999997 for `LotWorker2`; the director skips orders and sold spots another record of the company targets.
  - R7 Lot Worker 2 rests standing at a 5th rest point (2.6, 2.6) in the area frame; no 5th log, `Logs` stays 4.
  - R8 post `LotWorker2Post` (24, 5), same facing as Lot Worker 1.
  - R9 `Staff.MaxPerPlot` 4 → 5, `MaxPerServer` 24 → 30 (6 plots × 5).

## 2026-12-03 — owner: two code-task lanes in parallel until the RC10 freeze
Source: owner via the base chat, 2026-12-03 ~11:05: „Lass sagen das mehrere Aufgaben gleichzeitig gemacht werden“. OWNER DECIDED; extends (5) of "one release before the ad" (2026-12-02). Lane rules decided by the dispatcher, binding until the CM2-RC10 code freeze (Sun 2026-12-06 ~12:00 CET); the art lane runs on as before.
- R1 Lane 1 (main checkout): unchanged; owns Studio and Rojo (port 34872). Its playtests run only while lane 2 has nothing synced (lane 2 never edits the main checkout's `src/`).
- R2 Lane 2: its implementer works in its own local git worktree (Agent tool `isolation: "worktree"`; local branch only, never pushed as a branch; the 2026-11-29 "no worktrees" rule meant release files and release builds, not a temporary local worktree for code work); headless checks only (`lune run tools/check.luau`, ui_scan) inside the worktree.
- R3 Lane-2 merge: the lane-2 reviewer commits on the lane branch and rebases it onto local `main`; the branch is fast-forwarded into `main` (`git merge --ff-only`) in the main checkout only at a lane-1 task boundary, when the main checkout has no uncommitted changes in the files it touches; then pushed from `main`. No remote merge, no force-push. A rebase conflict: the lane-2 reviewer resolves it in the worktree or reports.
- R4 Studio for lane 2: its Studio steps go to "Studio-Test ausstehend" and run in a batch when lane 1 is idle and clean, or in the RC10 full and soak run. Tasks that need Studio at once (saves, money) stay in lane 1. Read-only Studio MCP use (e.g. `search_asset`) is allowed for lane 2 while no lane-1 playtest runs.
- R5 Save schema numbers stay distinct across lanes: CM2-35a = 29; CM2-STAFF2 plans none and takes 30 only if a bump turns out to be needed (see 2026-12-03 STAFF2 entry); next free 31 after that.
- R6 Before the freeze everything is on `main`; the RC10 full and soak run covers both lanes.
- R7 Starting pairing: lane 1 CM2-35a, then CM2-STAFF2; lane 2 CM2-STORMWIND and CM2-G18S (sound search, config values), then CM2-G9c and CM2-G9d.

## 2026-12-03 — owner: a much more appealing Robux shop before the ad (CM2-SHOPVIS)
Source: owner via the base chat, 2026-12-03 ~11:20: „wir müssen den Shop 10 mal cooler machen weil wenn wir wollen das die Leute auch was kaufen muss es ihnen schmackhaft gemacht werden mit Bildern und so“; follow-up: „dann stehen da bei manchen auch das die runtergesetzt sind und so wenn du mir den prompt gibst erstellt Chat gpt die Bilder“. OWNER DECIDED.
- R1: new task CM2-SHOPVIS (M, UI only) for CM2-RC10 if done and green by the freeze (Sun 2026-12-06 ~12:00 CET); lane 2, picked before CM2-G9c (the shop is what ad players see when they decide to pay).
- R2: UI only. No price, product, ID, grant or server change; `ShopConfig` prices and IDs unchanged; no paid product created or enabled; no Roblox price lowered.
- R3 (planner, honesty, 16+ audience and Roblox policy): no strike-through prices, no "was/now", no fake discount or timer. Value badges are computed in code from `ShopConfig` (cash per Robux against the Pinecone Purse): Sleigh +22 %, Cabin +26 %, Village +37 %, Mountain +45 % and "Best value"; Starter Pack "One-time offer" (it is one per player) with its real value (6x the cash per Robux). The Cash x2 pass carries "Our pick" (our recommendation), not "Popular" (no data behind it).
- R4 (planner): a real sale (lower Roblox price) is the owner's own paid-product action and not part of this task; no sale ribbon or sale config is built now.
- R5: pictures: the owner makes UI_ICON_BRIEF "Batch 6" (`assets/ui/raw/icon_sheet_6.png`, 4x3); until it is delivered and wired, the existing icons ship as the fallback. Delivered before ~Sat 2026-12-05 evening: a small follow-up wires the sheet (no code change, generated `UiAssets` only).

## 2026-12-03 — owner: the Layout tile comes back and opens layout mode (CM2-32/33 split)
Source: owner via the base chat, 2026-12-03 ~11:35: „wir hatten ja den Layout Button der soll wieder kommen und man kann alles verschieben auch ja hq und so“. OWNER DECIDED; partly reverses "remove the Layout action tile (CM2-NOLAYOUT)" (2026-12-02).
- R1: a visible "Layout" HUD action tile returns (art `art_tile_layout`, key L). It no longer starts tree placing (stocking stays on the bay's Stock prompt, NOLAYOUT's tutorial step at the bay stays); it opens the layout mode of CM2-32/33: move, turn and put away placed objects. The Decorate tile (B) stays for placing from the crate.
- R2 (planner): CM2-32/33 is split. **32/33a** Layout tile + layout mode for decor and the Cocoa Machine (reuses `decorPlacements` and DECO3 validation; no schema bump; does not need CM2-35c, which only reads placements) is in CM2-RC10 if done and green by the freeze. **32/33b** free HQ move (checkout, queue, cashier post and the HQ computer move with it; blocked by other structures; server-validated; persisted; schema 30, or 31 if CM2-STAFF2 takes 30) is in RC10 only if done and green by the freeze; the planner rates its risk high (customer paths, queue, keep-clear zones, every staff route, save schema) and expects it in the first update after the ad. **32/33c** the rest of the old entry (decorate inventory with search, clear all, stock zones with filters and priority) is after the ad.
- R3 (planner): the netting machine and its racks stay fixed for now (owner addendum 2 to "tree netting machine" ties them to the right of the bays and the delivery lane); moving them is not in 32/33a or b.
- Open (relayed by the base chat): display trees are assumed NOT movable (CM2-V2-MOVE was dropped about an hour earlier, same day); if the owner wants trees, or the netting machine, movable in layout mode, the planner files a follow-up.

## 2026-12-03 — CM2-G9c Lot Manager job (planner-high)
PROVISIONAL gameplay rulings of `docs/plans/CM2-G9c.md`:
- R1 The Lot Manager orders exactly `SupplierStockService.recommend(state).lines` and places it with `BusinessState.placeCart` (same path and prices).
- R2 It orders only while `BusinessState.storageUsed(state) < ReorderBelowTrees` (6), at most once per `OrderIntervalSeconds` (20 s) at the computer.
- R3 Order ID `"lotmanager:" .. state.revision .. ":" .. math.floor(clock)`; `placeCart` dedupes (`DuplicateOrder`); no client request-ledger entry.
- R4 Its orders count like player orders (history `OrderPlaced`, `spent`, quest "OrderTrees", SalesStats, Tutorial).
- R5 No cash reserve and no pause toggle (recommend never exceeds cash).
- R6 Walk: routed to the HQ door (`Entrance` attachment), then a straight leg to the desk; leaving is the reverse straight leg, then the normal route to the break area; without an HQ computer it stands at `FallbackPost`.
- R7 Desk point = `ComputerSpot.Position + hqPivot.LookVector * DeskOffset * FitScale` (DeskOffset 1.4), facing the `ComputerSpot`; checked in step 98 (e).

## 2026-12-03 — planner: CM2-32/33a rulings
Rulings of `docs/plans/CM2-32-33a.md` (layout mode for decor and the Cocoa Machine):
- R1: `Decor.Move {placementId, x, z, yaw}` keeps the id, the list position and the crate counts; `DecorPlacement.check` runs against everything but the entry itself. A missing id is `UnknownPlacement` (as PickUp). No shop-gate check (already placed). The own spot is allowed.
- R2: Turn in layout mode is a `Decor.Move` with the same x/z and yaw + 45 (mod 360).
- R3: Put away is the existing `Decor.PickUp` (the Cocoa Machine goes back to its flag crate, COCOA1 R1).
- R4: L opens layout mode; the NOLAYOUT "L starts stocking" shortcut goes; inside stocking L still toggles the row (its modal blocks layout mode).
- R5: a cocoa visit under way keeps its old stand spot; the cup pays while the machine is placed (COCOA1 R5).
- R6: gamepad selection in layout mode is out of scope (gamepad keeps the DECO3 hold-E pick-up); follow-up in CM2-32/33c.

## 2026-12-03 — owner: pause; display trees are not movable in layout mode
Source: owner via the base chat, 2026-12-03 ~12:30: „Wir machen eine Pause die 2 Sitzungen sollen die Aufgaben beenden und dann stoppen Bäume sind nicht verschiebbar“. OWNER DECIDED.
- R1: pause. The two running sessions finish their current tasks and stop; no new pick until the owner resumes.
- R2: display trees are NOT movable in layout mode. This closes the "Open" item of "the Layout tile comes back and opens layout mode" (same day): no follow-up for moving trees. Layout mode (CM2-32/33) moves decor and the Cocoa Machine (32/33a) and later the HQ (32/33b); the netting machine stays fixed (R3 there).

## 2026-12-03 — owner: new tree species for every HQ before release (CM2-G9d-c into RC10)
Source: owner via the base chat, 2026-12-03 ~12:40: „Wir brauchen auf jeden Fall bis zu Release noch für alle hqs neue Baumarten“. OWNER DECIDED.
- R1: CM2-G9d-c (HQ 3/4 species: Serbian Spruce, Nordmann Fir, Korean Fir, Spanish Fir; Golden Spruce, Blue Ice Cypress, Weeping Blue Atlas Cedar, Giant Noble Fir; 8 config entries and 24 tree models, cypress and cedar with new shapes) moves from "after the ad" to CM2-RC10 scope.
- R2 (planner): pick order on resume: wip/CM2-G9d-a + wip/CM2-G9d-M (upload pending) → CM2-G9d-c → wip/CM2-35c → CM2-28 → CM2-50 → CM2-RC10. G9d-c goes ahead of 35c and CM2-28.
- R3 (planner): G9d-c runs art first: the art lane starts the 24 models at once; the config entries follow when the models are near. No new gating code: the G9d-a gate covers HQ 3/4 (plan `docs/plans/CM2-G9d.md` D7: the `NewSpecies` unlock turns active once the config holds the species).
- R4 (planner): the CM2-28 balance pass includes the prices of all new species (HQ 2, 3 and 4).
- R5 (planner): the freeze rule stands: no Part placeholder live; a species ships only with its three models landed and uploaded.

## 2026-12-03 — owner: art uploads run by the owner in batches
Source: base chat, 2026-12-03: the auto-mode permission check refused `lune run tools/art/art.luau build` (the upload step) for the agents. OWNER DECIDED (owner via the base chat).
- R1: agents do not route around the permission check (no other tool, script or flag to upload).
- R2: the owner runs the uploads himself, one PowerShell loop per batch; the dispatcher sends the base chat the exact command as soon as a batch is ready, and the planner files it as a PC entry ("Für den Owner am PC"). First batch: PC-33 (CM2-G9d Part M, 12 tree models).

## 2026-12-03 — owner playtest feedback 2026-12-03 (seven RC10 tasks)
Source: owner playtest in Studio, 2026-12-03 15:08, relayed by the base chat; screenshots `docs/art/owner-feedback/2026-12-03/` (01 goal banner and Layout tile, 02 lot computer settings, 03 shop tabs). OWNER DECIDED (what); the order and the details marked PROVISIONAL are planner rulings.
- R1 goal banner: „es wird durchgängig die Quest angezeigt“ → the goal bar shows only when a goal or quest is new, briefly (`GoalBannerSeconds = 6`, PROVISIONAL), then hides; a "!" badge on the Quests tile marks unseen quests until the panel is opened (client-only, no save field). Task CM2-GOALPOP.
- R2 centre toast: „der Balken ist viel zu fett für die Schrift und die Schrift soll auch mittig sein“ → the toast height follows its text, text centred. Task CM2-TOASTFIT.
- R3 lot computer settings menu: flat code glyphs become illustrated pictures (Saves `emblem_save`, My team `team_3`, Back `arrow_left`; Find players and Sound new in UI_ICON_BRIEF "Batch 7", 2×1 sheet `icon_sheet_7.png`, PC-34; fallback pictures until then). Task CM2-PCSETICONS.
- R4 shop: pictures good, but „dass man nicht rumklicken muss, sondern scrollen kann“ → one scrolling list with section headers (Starter, Game passes, Cash, Boosts, Coming soon last); tabs stay as jump links; no price or product change. Task CM2-SHOPSCROLL.
- R5 layout mode: „dass die Kamera so hoch schwingt“ → the camera tweens to a top-down view of the own lot, tap or click selects an object, the camera returns on exit; touch must work. Task CM2-LAYOUTCAM.
- R6 netting machines: „man hat keine Animation, wie der Baum wirklich durchgeschoben wird“ → the tree visibly passes through the manual and the electric machine, bare in, netted out, synced to the existing cycle; client-side visual only. Task CM2-NETANIM.
- R7 the owner delivered `assets/ui/raw/icon_sheet_6.png` (Batch 6); its background has a semi-transparent noisy glow to clean when cut. Task CM2-SHOPART6 (the SHOPVIS follow-up).
- R8 (planner) status and order: all seven are ready, not started while the pause holds. Order: SHOPART6 → TOASTFIT → GOALPOP → SHOPSCROLL → LAYOUTCAM → NETANIM → PCSETICONS, in lane 2 beside the unchanged lane-1 resume order (PC-33 → G9d-a/M → G9d-c → 35c → CM2-28 → CM2-50 → RC10); with one lane only, after 35c and before CM2-28. Reasons: all seven are client UI or art (no save, money or server change), so they fit lane 2 and the RC10 freeze; the shop and the first-minute UI reach every ad player first; CM2-28 and CM2-50 must see the final build. Not green at the freeze Sun 2026-12-06 ~12:00 CET: ships after the ad.

## 2026-12-03 — planner: CM2-35c rulings
Rulings of `docs/plans/CM2-35c.md` (decor appeal, sightseers and tips):
- R1: decor appeal is computed live from `decorPlacements` (no saved field); moves and pick-ups apply at once; the Cocoa Machine counts 0.
- R2: item points = `Overrides[id]` or clamp(floor(sizeX × sizeZ × height / PointsDivisor + 0.5), MinPoints, MaxPoints) from `DecorFootprint.size` ("bigger decor = more appeal"). Percent = min(100, floor(points × 100 / Cap)).
- R3: extra customers (added to the cocoa extra credit) and a separate sightseer credit; both × the day/night rate; none while paused, held or without room.
- R4: a sightseer claims parking, gets customer number 0 (no sequence step), never calls `npcDecide`, never counts as visit, sale or walk-out.
- R5: one tip roll per sightseer visit, at its first counted look; tip = TipMin + floor((TipMax − TipMin) × percent / 100), never multiplied; at most `MaxTipsPerMinute` per company per 60 s (session window); replays and lost claims pay nothing.
- R6: no schema bump (29): optional day counters `sightseers`, `decorVisits`, `tips`, plus `salesStats.tipsTotal`; missing = 0; old servers ignore them; bounded by the 30-day window; nothing per visit is saved.
- R7: kill switch `SightseersEnabled = false` stops sightseer arrivals only (RC10 fallback); appeal, extra customers and the Analytics block stay.
- Cap 60, divisor 12, points 1-10, extra 0.15, sightseers 0.25, tip chance 0.5, tip $5-$20, 6 tips per minute: PROVISIONAL (CM2-28).

## 2026-12-03 — planner: CM2-GOALPOP rulings
Rulings of `docs/plans/CM2-GOALPOP.md` (goal banner only when a goal is new; "!" on the Quests tile):
- R1: the banner key is the goal identity, not its progress (`ladder:<step>[:collect]`, `quest:<period>:<slot>`, `claim:<period>:<slots>[:d<day>]`); progress text never re-pops.
- R2: a complete ladder goal ("Collect $150!") stays shown until collected (sticky): the card is its only claim button.
- R3: the 6 s (`UiTheme.GoalBannerSeconds`) run only while the card could show; a blocked pop waits (tutorial hint bar, modal, details, computer, hidden HUD, toast).
- R4: the "!" (`UiTheme.RailAlert`, key `questsNewBadge`) counts quest-board rows only, not the ladder; active = not claimed, not locked; rows rendered while the panel is open count as seen; it returns at a quest rotation or a bonus unlock outside the panel.
- R5: a save switch (`ActiveSaveId`) resets the banner's shown keys and the seen set. Seen state is per session, not saved.
- R6: a visible centre toast hides the card.
- 6 s, badge 24 px: PROVISIONAL.

## 2026-12-03 - Overhead camera in layout mode (CM2-LAYOUTCAM)
- C1: a tap or click on a Decor model (decoration or the Cocoa Machine) selects it and starts the move ghost; Turn and Put away stay on the bar (after Place! or Cancel). The Studio hook `select` stays select-only; `pick` is the tap path.
- C2: moves started from layout mode use pointer mode: the ghost starts on the entry's spot and follows the pointer only while the button or finger that began off the GUI is held; no hover follow. Crate placing keeps walk-follow.
- C3: the camera hangs straight down over the own lot (screen up = lot back), FOV unchanged, tween 0.6 s Quad Out both ways; whole lot in view above the bar (PROVISIONAL `LayoutView.CONFIG`).
- C4: the camera is restored at once for the exit reasons `died`, `character`, `company`, `save`, `plot`; every other exit tweens back.

## 2026-12-03 — implementer: CM2-G9d-c rulings (plan docs/plans/CM2-G9d-c.md, E1-E4)
- E1: `SpeciesOrder` after ConcolorFir: SerbianSpruce, NordmannFir, KoreanFir, SpanishFir (HQ 3); GoldenSpruce, BlueIceCypress, WeepingBlueAtlasCedar, GiantNobleFir (HQ 4).
- E2: wholesale S/M/L, rarity (typical M = 5 x M; PROVISIONAL): SerbianSpruce Common 45/60/88 (300); NordmannFir Uncommon 48/64/93 (320); KoreanFir Uncommon 51/68/99 (340); SpanishFir Rare 57/76/111 (380); HQ 4 (C2b): GoldenSpruce 66/88/128 (440), BlueIceCypress 72/96/140 (480), WeepingBlueAtlasCedar 78/104/152 (520), GiantNobleFir 87/116/169 (580).
- E3: `SpeciesShortNames` (placement title, 13 chars max): SerbianSpruce "Serb. Spruce", BlueIceCypress "Ice Cypress", WeepingBlueAtlasCedar "Atlas Cedar", GiantNobleFir "Giant Noble".
- E4: a level ships whole: its 4 config entries land on `main` only with its 12 models uploaded and on `main`; HQ 4 never ships partial. C2a (HQ 3) is in this commit; C2b (HQ 4) follows with its models.

## 2026-12-03 — implementer: CM2-28 rulings (plan docs/plans/CM2-28.md; PROVISIONAL, the owner may veto)
- Bands and model: hours to fund the next HQ (HQ cash + the lot levels and parking tiers it needs) at 2 h per HQ tier on fixed rolls: HQ 1 0.5-2.5 h, HQ 2 2-6 h, HQ 3 10-30 h; visit 90 s, walk-out 35 s, 4-star reviews, display filled to the lot cap with every unlocked species and size, species at the typical price, restock at wholesale, ladder >= 1.25x per HQ (`EconomySim_Test`).
- Measured before tuning: HQ 1 1.14 h (kept); HQ 2 7.24 h (over 6 h); HQ 3 52.46 h (over 30 h). After one pass: HQ 2 4.10 h, HQ 3 20.19 h; reputation hours 0.78 / 1.63 / 2.86 (all inside).
- Changed (old -> new): HQ 3 Alpine Hut $50,000 -> $28,000; lot 2 $5,000 -> $2,800; lot 3 $15,000 -> $8,300; HQ 4 Mountain Chalet $600,000 -> $230,000; lot 4 $100,000 -> $38,000; lot 5 $250,000 -> $95,000; lot 6 $1,000,000 -> $380,000. Reputation gates unchanged.
- Kept after review: species prices HQ 2-4 (5x ladder, `EconomyExploit_Test` E3); conversion values (the DemandSimulation bands hold; abandoned visits cost only time); decor, cocoa and event pack prices; tips (at most ~$1,800/h at 100 % decor, under 25 % of HQ 2 sales income). OBSERVED values (HQ 2 $2,500 / 250 rep, lot 1, Lot Manager) and OWNER DECIDED parking costs untouched.

## 2026-12-03 — owner: spawn pop-ups 5 s later; tutorial in RC10 (CM2-SPAWNPOP)
- Owner (~16:55, relayed by the base chat, verbatim): „noch eine sache die ich noch verandern wurde nahmlich wenn man spawnt das die pop up fenster so 5 sekunden spater kommen als gerade“. Meaning: every window that opens by itself after spawning into a save appears about 5 s later than before. Planner scope (plan `docs/plans/CM2-SPAWNPOP.md`): Daily/Quests auto-open 0 → 5 s, "Welcome back!" 2 → 7 s, first Robux offer 300 → 305 s after `CompanyReady`; one constant `GameConfig.SpawnPopups.ExtraDelaySeconds = 5` (OWNER DECIDED). Toasts, banners, the goal bar and the pickers are not pop-up windows and stay as they are. RC10 task, before the code freeze Sun 2026-12-06 12:00 CET.
- Owner (~17:00, verbatim): „tutorial soll noch in den release rein“. Meaning: the tutorial is not delayed (it starts at spawn as now), the delayed pop-ups must not cover or block its first step, and CM2-49 (tutorial) and CM2-49T (owner phone time) belong in the CM2-RC10 scope. The owner's phone time still comes through PC-12 (unchanged).

## 2026-12-03 — owner: Advent reveal, Limited decor on Advent Sundays, missed doors lapse (CM2-ADVRULES, CM2-ADVREVEAL, CM2-DECOPICS)
- Owner (~18:35, relayed by the base chat, voice input, verbatim): „auf jeden Fall noch kommen, ist, wenn man beim Adventskalender eine Tür öffnet, dass es dann so eine coole Animation gibt, dass dann nicht das dann, also, weil ich habe das gerade getestet und irgendwie war es so, man weiß gar nicht, was man jetzt eigentlich bekommen hat, dass dann in der Mitte vom Screen so was Cooles kommt, dass dann halt so dieses Cash-Symbol kommt und dann halt so eine Zahl hochgeht von 0 bis halt zu dem, was man halt gewonnen hat. Und ich will auch, dass man bei immer den Adventen, dass man immer was bekommt. Und die Zeit soll sich auch anpassen. Auch, also wenn man eins nicht abholt, dann heißt es, dass man es nicht bekommt. Also immer, wenn Advent ist, bekommt man ein Deko von unseren 20 oder 40 Deko-Dingern. Und da soll dann auch Limited stehen. Und generell, ja. Sag mir dann noch, welche Symbole ich machen soll. Und übrigens für die Deko, wo da jetzt Bilder für die 3D-Modelle sind, das sollen auch noch richtige Bilder von ChatGPT geben. Gib mir da einfach einen Prompt oder mehrere Prompts."
- Owner (~18:45, verbatim): „bevor die animation gemacht wird suche ich ein gutes plugin dafur raus". **Superseded** by the next line.
- Owner (~19:00, verbatim, answer to "Kein Plugin, die Animation im Code bauen?"): „okay dann machen wir das so aber die soll schon cool aussehen aber auch nicht zu ubertrieben". **Binding:** no plugin; the reveal is built in code like the other pop-ups.
- Meaning (OWNER DECIDED unless marked): (1) **Reveal** (CM2-ADVREVEAL, RC10, before CM2-50): opening a door shows a centre pop-up: the reward symbol (cash coin) with the number counting from 0 to the amount, the rest of the reward as small chips, decor with a "Limited" tag; short and clean (pop-in, soft rotating shine, count-up, closes after ~4 s or on tap), no screen-wide effects. Its end state never depends on a tween (`task.delay` guards). Timings and sizes PROVISIONAL. (2) **Advent Sundays always give a Limited decor** (CM2-ADVRULES): the Sunday doors inside the calendar, Dec 6, 13 and 20 (2026; the 1st Advent, Nov 29, lies before door 1), give cash, reputation and one of the 6 calendar-only Advent decor items. PROVISIONAL: "Limited" = the 6 `GameConfig.Advent.DecorItems` (never sold); the reward comes on top of cash and reputation (the door is a "special" like Dec 6 and Dec 24); picks Dec 13 `AdventSnowman` (moved from Dec 16), Dec 20 `AdventGingerbreadHut` (moved from Dec 21); amounts Dec 13 $4,000 + 350 rep, Dec 20 $5,000 + 450 rep; Dec 16 becomes 300 rep, Dec 21 the 2400 s Cash Rush. "20 oder 40 Deko-Dinger" read as our existing decor catalogue (25 ids), not a new set. (3) **Missed doors lapse**: only today's door can be opened (server UTC day); an earlier unopened door answers `DoorMissed` and shows grey "Missed". Supersedes PRODUCT_SPEC "Missed doors can be opened until Dec 24" and CM2-A1's catch-up rule. "Die Zeit soll sich auch anpassen" read as "doors follow the real date" (already so); PROVISIONAL: the day boundary stays 00:00 UTC (01:00 CET). (4) **Symbols** for the owner: Batch 8 (reveal coin, star, hourglass, shine, empty Limited ribbon, missed door). (5) **Decor pictures**: ChatGPT pictures replace the 3D renders in the crate and decor shop (CM2-DECOPICS): Batches 9-11, 25 items; prompts in `docs/art/OWNER_ADVENT_DECOR_PROMPTS.md`; uploads by the owner (PC-35).
- Open questions for the owner (defaults above apply until answered): Sunday decor on top of cash (default) or instead of it; compensation for the 1st Advent (Nov 29) or for doors missed before RC10 (default none); day change at 00:00 UTC (default) or 00:00 CET; should weekday decor doors (Dec 5, 11, 24) also say "Limited" (default yes, all 6 Advent items are Limited).
- Owner (~19:20, relayed by the base chat with two Studio screenshots of the "Welcome back!" card and the left HUD tiles, verbatim): „Das funktioniert, genau. Bei dem ersten Foto, wenn hier nur so wenig Text ist, dann kann man auch einfach den Text größer machen vielleicht. Und aber auch einfach mal so 4/5 abschneiden oder so. Das heißt, also, dass es halt einfach nicht mehr so lang ist, sondern halt, keine Ahnung, wenn das jetzt 10 cm breit ist, dass es halt nicht mehr 20 cm nach unten geht, sondern halt so 5 cm nach unten geht. Noch eine Sache, hier auf der linken Seite mit dem Shop, Quests, Game Pass, Advent und Event, dass man die nicht verändert, aber einfach so ein bisschen größer macht. Aber nur, keine Ahnung, ein bisschen, so 10% größer." Meaning (OWNER DECIDED; numbers PROVISIONAL): "Das funktioniert" confirms the delayed spawn pop-ups (CM2-SPAWNPOP) and the HQ 3 trees. (1) **CM2-WBCARD**: the "Welcome back!" card (`ReturnPanel`) keeps width, frame, title and the "Let's go!" button but is only about half as tall as wide (520 x 260 desktop instead of 520 x 600) and its line text is larger (15 → 20 px; 16 px on phones). (2) **CM2-HUDTILE10**: the left HUD tiles (Shop, Quests, Gamepass, Advent, Event) keep their look and become 10 % larger (every `HudTiles` size of the column, regular and compact, x 1.1 rounded); the bottom action tiles (Layout, Decorate) and the pills stay as they are.
- 2026-12-03 CM2-HUDTILE10 planner ruling (MINOR, no owner input needed; plan `docs/plans/CM2-HUDTILE10.md`): the left HUD tiles are x1.1 on desktop and tablet as the owner asked (column 147x233 fits the desktop cap). On phones the x1.1 sizes (column 100x133 = 13300 px2) break the CM2-UIHALF area cap of 55 % (11781 px2), so phones get about +5 % per side: tile 46x36, wide 95x34, gap 3 (column 95x124 = 11780 px2, cap 11781). The UIHALF cap is not relaxed; the phone reading belongs to the RC10 phone check.

## 2026-12-03 — owner: "Owned" picture, larger supplier rows (CM2-OWNEDART, CM2-SUPPROWS)
- Owner (~19:50, voice, relayed by the base chat with two Studio screenshots: the Robux shop with the Tree Lot Starter Kit and a plain brown "Owned" button; Lot Manager → Tree Supplier → Buy trees with the Douglas Fir Small/Medium/Large rows): „…wenn man irgendwas besitzt … also wenn da halt own steht, dass wir da auch ein Bild haben von. Dann, nächste Sache. Hier beim Lot Manager, dass man die Schrift größer macht und die Bilder größer macht. … dafür brauche ich jetzt keine ChatGPT-Bilder mehr. Aber einfach, dass man die Schrift größer macht und die Bilder größer macht und die Schrift ein bisschen nach rechts macht und das Bild größer macht dann auch, natürlich." He announced more UI picture wishes ("noch ein paar Sachen").
- Meaning (OWNER DECIDED; sizes PROVISIONAL): (1) **CM2-OWNEDART**: every place that shows an owned state (shop "Owned", event shop "Bought", Cocoa Machine "Yours!") gets an owner picture instead of the plain brown button: a green "owned" button skin without text (the game writes the word over it, localized) plus a check badge on the shop card picture. The owner makes the picture with ChatGPT (Batch 12, sheet `icon_sheet_12.png`, `docs/art/OWNER_UI_PROMPTS.md`; PC-36); the upload is the owner's (DECISION_LOG "art uploads run by the owner in batches"); while the key is missing today's button stays. The decor count "Own: N" is not an owned state (the item can be bought again) and keeps its text. (2) **CM2-SUPPROWS**: the Tree Supplier rows keep their layout with larger line text, a larger tree picture and the text moved a little right; no new pictures; phones stay inside the existing rules (12 px text floor, 44 px hit areas, row height unchanged), as CM2-HUDTILE10 kept the UIHALF cap.
- Both are RC10 scope before CM2-50 (Launch order item 1c); client UI and art only, no save, money, purchase or server change. What misses the freeze (Sun 2026-12-06 ~12:00 CET) ships after the ad. PC-37 files the owner upload of the CM2-DECOPICS pieces (sheets 8-11 cut in `9621acf`, PC-35 done).

## 2026-12-03 — owner: favorite prompt, invite button, Advent for new players, community boost (CM2-ADVNEW, CM2-COMMBOOST, CM2-FAVPROMPT, CM2-INVITE)
- Owner (~21:30, relayed by the base chat, verbatim): „Ja alles einbauen. Und was ich auch noch will, ist, dass wenn man das Spiel liked und der Community joint, dann bekommt man für 30 Minuten mal 2 Cash.“ "Alles" = the base chat's three proposals (1-3 below). Addendum (relayed the same evening, verbatim): „Das soll nach 12 min Spielzeit als Pop up kommen“ (item 4).
- Meaning (OWNER DECIDED unless marked; RC10 scope, before CM2-50, Launch order item 1d):
  1. **CM2-FAVPROMPT**: once per client session, after the player collects goal 2 of the ONB4 goal ladder, the game calls `AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)`. No reward of any kind.
  2. **CM2-INVITE**: an "Invite friends" button in the Team/Saves panel calls `SocialService:PromptGameInvite` (hidden when `CanSendGameInviteAsync` is false). No reward.
  3. **CM2-ADVNEW**: Advent doors dated before the player's first play day show as plain past doors (number only, closed door art), not "Missed". Advent progress is per player profile (CM2-A1), so "first play day" = the profile's `createdAt` UTC date; profiles the WelcomeGift legacy rule marks as pre-existing (`legacyState == "Done"`) and profiles created before Dec 1 keep the CM2-ADVRULES lapse rule unchanged. Display only: the server still rejects those doors with `DoorMissed`, no reward changes. Reason: players arriving from the ad on Dec 6 would otherwise see 5 "Missed" doors. GAME_DESIGN §11 line on missed doors corrected the same day.
  4. **CM2-COMMBOOST (community boost)**: joining the Roblox group (`GameConfig.DailyRewards.GroupId`, the same group as the 2x daily-reward bonus) gives x2 cash for 30 minutes, once per player (not per save, not per session), server-authoritative and idempotent. Only the group join is checked and rewarded (server-side membership check); likes cannot be detected and rewarding likes or favorites is widely treated as against Roblox rules, so the UI may say "give it a like" but only the join earns the boost (base chat default reading, owner did not object). Pop-up (addendum): opens by itself after `12*60` s of play time in the session (time in a loaded save, not in the save menu), at most once per session, never after the boost was claimed, never over the tutorial or another window (it waits until the screen is free). The favorite prompt stays at goal 2. Hidden while `GroupId == 0`; the owner creates the group and sends the ID (PC-38); setting it also turns on the existing daily group bonus.
- Stacking (PROVISIONAL, planner): the boost is 1800 s of the existing Cash Rush (`purchases.boosts.CashX2` of the save being played, capped at `ShopConfig.BoostCapSeconds`, counting down only while that save is played), the same path as Advent and quest boost rewards. So it extends a running Cash Rush instead of adding another x2, and multiplies with Golden Till (x4 total), exactly like a bought Cash Rush (`Purchases.cashMultiplier`).
- Tiers: ADVNEW M (read-only derived view plus client, no save write, no money); COMMBOOST L (money, profile guard field, remote with rate limit); FAVPROMPT and INVITE S (client only).

## 2026-12-03 — owner: the experience stays on the owner's user account for RC10 and the ad (CM2-GROUPXFER)
- Owner (base chat, evening, verbatim): „Ok dann lassen wir es erstmal bei mir“. The transfer to the community NugatIndustries (group 140777119) waits until after the ad (from Thu 2026-12-10 09:00 CET); filed as `later` task CM2-GROUPXFER. Nothing changes before the code freeze; GroupId 140777119 for the daily bonus and CM2-COMMBOOST is unaffected (group membership works for a user-owned experience).

## 2026-12-03 — owner: season pass later, rolls and gift dropped, cars in RC10 (CM2-G17, CM2-ROLLS, CM2-V2-GIFT, CM2-TRAFFIC)
- Owner (~22:15, relayed by the base chat, verbatim): „Ja, also bei 2 passt es, was du gesagt hast. 3, nein, das will ich noch vor Release machen, wir haben genug Zeit dafür. Geschenkknopf machen wir weg. Also die verschenken Funktion“. He answered the base chat's advice: (1) season pass yes, design doc only after the ad, premium track off until he approves; (2) paid rolls drop; (3) cars later; (4) gift right after the ad.
- Meaning (OWNER DECIDED):
  1. **CM2-G17 season pass**: approved as a design doc only, after the ad; status `later`. No paid product; the premium track and any Robux product stay off until the owner approves them separately.
  2. **CM2-ROLLS paid random rolls**: dropped.
  3. **CM2-TRAFFIC customer cars on the village road**: in RC10 scope, before CM2-50 (Launch order item 1e), so CM2-50's release full run covers it. Behind `GameConfig.Traffic.Enabled` (ships true; false keeps today's 2-s drive exactly). A phone frame-time check is required (RC10 live check (8)); for this task it overrides the 2026-11-25 rule "FPS measurements gate no tick". Freeze rule: not green by Sat 2026-12-05 12:00 CET (risky-work cutoff) means it ships with the switch off and the rest moves after the ad.
  4. **CM2-V2-GIFT gift button**: dropped; there is no gifting feature.
- Planner rulings for TRAFFIC (plan Amendment 2, PROVISIONAL): with traffic on, the passers-by Square loop moves north of the car ring (`Passersby.Square.trafficPoints`); Studio budget gate mean server Hz >= 55, min >= 40, send <= 200 kbps, else tick 1/20 once; `Npc.MaxVisitSeconds` 450.

## 2026-12-03 — owner: a bus with passengers, VIP guest for 5 Robux in a sports car (CM2-BUS, CM2-VIP, art tasks)
- Owner (~22:30, relayed by the base chat, verbatim): „Bei den Autos soll auch ein Bus fahren wo Passagiere einfahren es soll auch noch vip Gäste geben wo man Robux bezahlt das der was kauft der bezahlt einmalig das 10fache und der kostet 5 Robux der soll ganz am Anfang kommen und dann ale 10 min der soll reich aussehen und in einem Sportwagen kommen“. Reading below as the base chat gave it to the owner (he may still correct it). RC10 scope after CM2-TRAFFIC, before CM2-50 (Launch order item 1f).
- Meaning (OWNER DECIDED unless marked):
  1. **CM2-BUS**: besides the customer cars a bus drives the village road and stops near the lots; passengers get off and walk in as customers. Own task, not a TRAFFIC amendment (TRAFFIC's plan is already over its size budget and the bus needs a vehicle length, a stop and carless visits). Planner rulings (PROVISIONAL, settled in its plan): passengers count against the lot's normal arrival rate (the bus adds no customers, so no economy change), buy like normal customers and carry their tree on foot back to the stop (no car order, no loading); behind `GameConfig.Traffic.Bus.Enabled`.
  2. **CM2-VIP**: a developer product **"VIP Guest", 5 Robux**, approved by the owner for this feature only. The owner creates and enables it himself (PC-39); engineering creates, enables or publishes nothing. A rich-looking VIP arrives in a sports car and waits at the lot entrance with a prompt; paid, he buys one tree and pays **10x** its price once; unpaid he leaves after 90 s, nothing happens. First VIP 20 s after the tutorial is Done ("ganz am Anfang", never during the tutorial), then every 10 minutes of loaded play. Hidden while the product ID is 0.
  3. **Art**: CM2-BUSART (bus), CM2-VIPCARART (sports car), CM2-VIPLOOK (rich VIP look), all original, per MODEL_INTEGRATION; mesh uploads by the owner in a batch (DECISION_LOG "art uploads run by the owner in batches").
- Planner rulings for CM2-VIP (plan `docs/plans/CM2-VIP.md`, PROVISIONAL where marked): the receipt grants a saved pending count `purchases.vipGuests` (optional field, nil = 0, no schema bump, like ONB4 `goalStep`); the 10x is booked at the sale and uses up one pending VIP, so a receipt that arrives after the VIP left still brings a paid VIP and no purchase is lost; the VIP ignores the snowstorm multiplier, Cash x2 (pass or boost) applies on top (PROVISIONAL); the prompt is a server-side ProximityPrompt, no new remote; the product has its own category and never shows in the shop tabs or the offer pop-up. Audience: a plain developer product, no paid random item, so no PolicyService gate (16+ rule unaffected).
- Freeze (Sat 2026-12-05 12:00 CET risky-work cutoff): CM2-BUS starts only once CM2-TRAFFIC is green and not after Fri 2026-12-04 18:00 CET, otherwise `later` and CM2-VIP goes next; any of the two not green by the cutoff ships with its switch off (`Traffic.Bus.Enabled`, `VipGuest.Enabled`) and the rest moves after the ad.

## 2026-12-04 — owner: layout mode by the tile only, the L key goes (CM2-LAYOUTFIX)
- Owner (~16:35, playtest feedback relayed by the base chat, verbatim): „Noch ein paar Sachen für den Layout bewegen. Man kann nichts bewegen. Man hat immer die Ansicht. Und man muss L drücken. Man kann nicht direkt auf den Layout-Button drücken. Und am besten ist mit dem L machen wir weg. Man muss mit der Maus auf den Layout-Button drücken."
- Reading (base chat): (a) in layout mode nothing can be selected or moved (decor, Cocoa Machine); (b) the top-down view stays (no return on exit, or stuck in it); (c) clicking the Layout tile does not open layout mode, only L does; (d) OWNER DECIDED: the L hotkey is removed completely.
- Meaning (OWNER DECIDED for d; planner-high rulings for the rest): layout mode opens only by the Layout tile (mouse click or tap) and closes by its Done button (the action tiles stay hidden while any window is open, unchanged), so the layout bar's Q exit goes too; R (turn) stays; the stocking L (toggle row), the B key (Decorate) and the ghost's Q (cancel a move) are not layout open/close keys and stay. (a)-(c) are bugs: task CM2-LAYOUTFIX (tier L, cause to be confirmed with real clicks first). Likely causes: the HUD action row is `Interactable = false`, which also disables its buttons (tile clicks never fire; Studio checks used the `press` hook); a click on a decor starts the ghost but the picking press does not drive it, so it moves only after a second press-and-drag (ruling: the picking mouse press now drags the ghost at once; touch keeps tap, then drag). RC10 scope, before CM2-50; not green by the freeze it ships after the ad.

## 2026-12-04 — owner: post-Christmas season, rebirth, delivery van, market visits (CM2-SEASON2, CM2-REBIRTH, CM2-DELIVERY, CM2-VISIT); event pictures in RC10 (CM2-EVENTART)
- Owner (~17:10, relayed by the base chat, verbatim, answer to the base chat's four-point proposal): „Ja, mach einfach, ist mir egal. yalla abfahrt". Reason given in the proposal: a Christmas-tree game loses its players after 25.12.
- Meaning (OWNER DECIDED: items 1-4, their order and the rules below; values PROVISIONAL, settled by the plans):
  1. **CM2-SEASON2 post-Christmas season, top post-ad priority:** from 2026-12-26 the market becomes a New Year / winter market. Progress, staff, HQ, lot, decor owned and money stay; the goods, the seasonal decor on sale and the events change. Target: the code is live before 25.12 and flips by itself by the calendar. Planner rulings (PROVISIONAL): switch at 2026-12-26 00:00 UTC (server time, like the Advent days); config name `GameConfig.MarketSeason` (not "Season", which is the G17 season pass); the 16 slots of `GameConfig.SpeciesOrder` keep their ids, prices, sizes and unlock order and only change name, model and picture per season (winter goods such as firewood, sleds, skates, winter gear and, at the top, fireworks; the list is set by CM2-SEASON2-D), so stock, orders and money paths need no migration and the economy does not change; a save change, if the design proves one is needed, takes schema 33.
  2. **CM2-REBIRTH prestige:** reset the market for a permanent bonus; tier L (save and money). Planner default (PROVISIONAL, the plan balances it): +0.5 cash multiplier per rebirth (x1.5, x2.0, ...), capped at 10 rebirths, needs HQ tier 4; schema 34 (33 if SEASON2 needs none).
  3. **CM2-DELIVERY** (tree delivery van to village houses) and 4. **CM2-VISIT** (visit and rate other players' markets, leaderboard): `later` rows only, no work now.
- Rules: CM2-LAYOUTFIX (done) and CM2-RC10 come first. Design documents and plans may land on `main` (docs only); code runs on `wip/CM2-SEASON2` and `wip/CM2-REBIRTH`, branched from `main`, with files disjoint from the wip chain (GAMEPAD, FIRSMALL-B, G9d-b, 32/33b) where possible. No merge into `main` before the ad ends (Thu 2026-12-10 09:00 CET). Save schema: `main` 29, G9d-b 31, 32/33b 32; next free 33 (SEASON2), then 34 (REBIRTH). Post-ad merge order (backlog Launch order item 3): GAMEPAD, G9d-b, 32/33b, then SEASON2 (target: published by Sun 2026-12-20), then FIRSMALL-B with V2-SPT, BREAKART2, REBIRTH.
- **CM2-EVENTART (planner ruling, same refresh):** the owner delivered Batch 13 (`assets/ui/raw/icon_sheet_13.png`, `docs/art/OWNER_UI_PROMPTS.md`; his RC10 feedback "immer noch keine Bilder für Events"). Client UI art with today's look as fallback, so it is RC10 scope before CM2-50: cut now, owner upload PC-43, then wiring. Not done and green by the freeze (Sun 2026-12-06 ~12:00 CET): it ships after the ad from `wip/CM2-EVENTART`.

## 2026-12-04 — owner: Advent reveal and Analytics chart look bad, player cannot net a tree himself (CM2-NETSELF, CM2-ADVREVEAL, CM2-ANALYTICSBARS)
- Owner (~17:40, playtest feedback relayed by the base chat, verbatim, shortened): „Die Animation beim Adventskalender sieht miese … Scheiße aus, weil da dann diese Sanduhr ist und da 15 Minuten steht. … Da steht jetzt hier unten … irgendwas. Das soll cooler aussehen … Das sind 5-jährige Roblox-Kinder, die verstehen das nicht. … Lot Manager bei den Analytics: … Das soll cooler aus. Hier oben, das sieht gut aus …, aber mit diesen Balken hier … Was sind das für Balken? Das sieht absolut Dogshit aus, und man kann die Netzmaschine nicht selbst benutzen."
- Screenshots: `docs/art/owner-feedback/2026-12-04/advent-reveal.webp` (door 4 open, small line "Door 4: +15 min Cash Rush!" at the bottom), `docs/art/owner-feedback/2026-12-04/analytics-bars.webp` (Day 93, 7 days tab: flat dark-green bars with big gaps, no day labels).
- Meaning (OWNER DECIDED: all three are fixed; look rules from the base chat's reading, details settled by the plans):
  1. **CM2-NETSELF** (L, cause unknown): the player can net a tree at the netting machine himself (bring a tree, prompt, short animation, netted tree), also when a Netter is employed. Lead to confirm first: since CM2-NET4 the server refuses the manual hold with `UseRack` once the electric machine is owned (`CompanyNetting.beginHold`), and the NetTree prompt only shows while carrying an un-netted tree (`WorldLabels` `refreshNetPrompts`).
  2. **CM2-ADVREVEAL** (M): the door reveal is readable at a glance by 5-year-olds: a big reward picture and one short big word ("CASH RUSH!", "x2 CASH!"); no minutes, no small print; a timer only as a small bar or ring; burst, sparkles, a bounce, "cool aber nicht zu übertrieben" (owner, earlier). The reward line under the calendar becomes big and icon-based.
  3. **CM2-ANALYTICSBARS** (S): "Trees sold per day" becomes a real chart: one fixed slot per day with a day label, rounded gradient bars in the game style with the value on top, zero days as a small stub, today highlighted, a baseline. The stat cards and the Today / 7 days / All time tabs stay.
- Owner (~17:50, via the base chat, verbatim): „Was ich dir gerade gesagt habe, soll auch noch vor Release rein.“ OWNER DECIDED: all three are **RC10 must-haves**, not "if it fits"; SEASON2 and REBIRTH stay post-ad.
- Rules: pick order EVENTART (step 1 is only a cut that starts the owner upload PC-43), NETSELF, ADVREVEAL, ANALYTICSBARS, all before CM2-50 and CM2-RC10. Risky changes keep a switch or fallback (NETSELF: `GameConfig` switch, off = today's behaviour; ADVREVEAL: client flag for today's reveal; ANALYTICSBARS: none, client-only chart). One not green at the freeze (Sun 2026-12-06 ~12:00 CET): hasseln tells the base chat and it ships in RC10 with its switch or fallback off.

## 2026-12-04 — planner-high: CM2-NETSELF rulings (plan docs/plans/CM2-NETSELF.md; behaviour OWNER DECIDED 2026-12-04, R2 and R4 PROVISIONAL)
- R1 Switch `GameConfig.Netting.SelfNetElectric = true`; `false` = today's behaviour exactly (no `NetTree` on the electric machine, `UseRack` for every hold and `Order.Net`, `DropTree` shown).
- R2 (PROVISIONAL) With the switch on the electric machine gets the same `NetTree` hold prompt as the manual one on `MachineBase`, and players no longer see "Drop tree": the client hides the player's `DropTree` prompt (one prompt, no E-key clash). The server still accepts `Order.Drop` (staff use it; a client sending it is validated as today).
- R3 Staff are unchanged: on the electric machine the Netter and Lot Worker keep the rack path (`staffNetBegin`/`staffNetFinish` answer `UseRack`); on the manual machine the Netter's hold keeps the player out with `MachineBusy`.
- R4 (PROVISIONAL) Hand-netting on the electric machine gets the 25 % sale bonus: a player hold there nets with `netMethod = "electric"`, so `ElectricSaleBonus` is paid at load as for a dropped tree (the owner paid $10,000 for the machine; hand-netting must not earn less). No `rackOutAt`, no `queuedAt`; no schema change.
- R5 The electric queue never takes the machine lock; a player may hand-net while the queue runs. Two players on one save still get `MachineBusy` from each other.
- A1: the netting prompt registry is strong and pruned (weak Instance keys are GC-dropped, CM2-UVF2-D1); this was the cause of "cannot use the netting machine yourself". The WorldLabels script carries Studio-only NetProbe* attributes.

## 2026-12-04 — owner: decor economy rework, cash half and Robux half (CM2-DECORECON)
- Owner (~18:30, via the base chat, verbatim): „Was ich noch gerne verändern würde, ist die Dekorations-3D-Modell-Dinger sollen auf jeden Fall teurer werden. Und so die Hälfte kriegt man für Münzen, aber für sehr viele Münzen. Und die andere Hälfte für Robux. Und die werden halt immer teurer. Und je teurer die sind, desto mehr Customer ziehen die an. Und es soll auch dazu geschrieben werden.“ Plus: „Update nach Update, geile Sachen bringen“.
- Meaning (OWNER DECIDED): decor gets clearly dearer; about half is sold for a lot of cash, the other half for Robux; within each half the price rises and a dearer item draws more customers; the effect is written on every decor card. The game keeps getting new content update by update.
- Owner confirmed three planner defaults via the base chat (verbatim „sind ok“); now OWNER DECIDED, no longer PROVISIONAL: (1) the cash ladder $2,000 to $90,000 with a payback of about 10-20 h of play; (2) CM2-DECORECON-b (Robux decor) is the first post-ad update, before CM2-SEASON2; (3) the card shows the percent, "+X% customers".
- planner-high rulings (plans `docs/plans/CM2-DECORECON-a.md` and `-b.md`; numbers PROVISIONAL unless named above):
  - R1 Cash ladder (`GameConfig.DecorShop.Items`, ids unchanged), price → customers: GiftPile 2,000 → +2 %, SnowyBench 3,500 → +3, FirewoodStack 6,000 → +4, SkateSign 10,000 → +5, SantaMailbox 15,000 → +6, LanternRow 25,000 → +8, LightArch 40,000 → +10, CarouselHorse 60,000 → +12, ChristmasPyramid 90,000 → +15. Price and customers rise strictly together.
  - R2 `DecorAppeal`: 1 point = 1 % more customers; only the 10 strongest placed items count; total capped at `Cap = 80` (+80 %). Free Advent and event decor give 1-3 points (volume / 40); the Cocoa machine card shows its own +10 %.
  - R3 Event packs follow (about half the shop value, CM2-45c R2): FairPack $55,000, ChristmasEvePack $110,000.
  - R4 Save schema stays 29; owned decor stays; no refunds or migration.
  - R5 Robux half (-b, replaces CM2-V2-PDC; "animated" dropped, static models with glow parts): the 9 premium decor of the Robux shop at the unchanged prices 49-149 Robux give +10 % to +25 % (LanternBoardwalk 10, FarmTruck 12, SnowGlobe 13, WorkshopElf 13, ToyTrain 16, SnowMaker 16, FatherChristmas 16, PhotoCorner 20, VillageExpress 25). Same cap for cash and Robux: Robux is faster, not stronger at the top.
  - R6 A premium decor is granted only by the server receipt path into the save's decor crate, once per receipt; `Shop.Prompt` refuses with `DecorFull` at the crate limit; without its product ID it stays "Coming soon" and is never prompted.
  - R7 The owner creates the 9 developer products himself (PC-44); agents never create or enable a paid product.
- Split: CM2-DECORECON-a (cash ladder and badge, M; in RC10 if done, headless green and Studio PASS by the freeze, else `wip/CM2-DECORECON-a` with the first post-ad update), CM2-DECORECON-m (9 models, MODEL), CM2-DECORECON-b (L), CM2-DECORECON-ID (S, after PC-44). Merge order: right after CM2-GAMEPAD, before CM2-SEASON2.

## 2026-12-04 — owner: implementers on Opus 5.5 high until the weekly reset is used up (temporary)
- Owner (~18:50, directly to the base chat, verbatim): „Die Coder sollen jetzt wieder auf Opus laufen. Und high, aber nur wegen Wochen-Reset.“
- Meaning (OWNER DECIDED, temporary): `implementer`, `implementer-high` and `implementer-opus` run on Opus 5.5 with effort high. The base chat edited the three agent files and the routing table in `.claude/skills/cm2-task/SKILL.md` itself (normal routing noted there).
- Revert to the normal routing (S Sonnet medium, M Sonnet high, L Opus medium) when the owner says so or when the weekly usage after the reset reaches about 90 %, whichever comes first. Other agents unchanged.

## 2026-12-04 — owner: cheaper Robux cash products for RC10 (CM2-PRICES)
- Owner (~19:10, via the base chat, verbatim): „Aber die Preise für alles, also Hot Sit-Around passt, Cash Rush machen wir auf 9 Robux, Mountain Treasury machen wir auf 699 Robux. Dann Village Vault machen wir auf 499, Cabin Chest machen wir auf 199, Slay Sack machen wir auf 76, Pinecone Purse machen wir auf 19 und Treelord Starter Kit machen wir auf 49.“ Asked to clarify: „79, Geldbeträge bleiben gleich es soll alles einfach gunstiger werden“.
- Meaning (OWNER DECIDED): BoostRested Hot Cider Round 5 (unchanged); BoostCashX2 Cash Rush 10 → 9; CashMountain 1499 → 699; CashVillage 599 → 499; CashCabin 249 → 199; CashSleigh 99 → 79; CashPinecone 29 → 19; StarterPack 79 → 49. Cash and reputation amounts stay; game passes and the premium decor prices stay.
- Rules: in RC10 (CM2-PRICES, after CM2-VIPID is committed, since both edit `ShopConfig.lua`). The owner changes the 7 Creator Hub prices only at the RC10 publish on Sun 2026-12-06, never before (the live RC7 would show the old prices). Derived shop texts (bonus %, Best value, Starter multiple) follow from config.

## 2026-12-04 — implementer: CM2-VIP rulings (plan docs/plans/CM2-VIP.md with Amendment 1; behaviour OWNER DECIDED 2026-12-03, timings PROVISIONAL)
- No schema bump: `purchases.vipGuests` is an optional saved integer (nil = 0, valid 0..`VipGuest.PendingCap` 20, `normalize` clamps), like CM2-ONB4 `goalStep`; old builds keep it (whole-table save). Only a granted `VipGuest` receipt raises it; a replayed receipt grants nothing (receipt ID in the save).
- The VIP ignores the snowstorm: his sale pays `salePrice x 10` (`VipBonus` = 9 x salePrice) whatever the storm; Golden Till and Cash Rush (cash multiplier) apply on the 10x price. Quest progress and the order's `salePrice` stay the base price.
- The product ID stays 0 until the owner creates it (PC-39): then no offer spawns and nothing is prompted; `GameConfig.VipGuest.Enabled = false` turns the whole feature off (paid pending VIPs wait in the save). Nothing is created or enabled on Roblox by engineering.
- Texts (Amendment 1): `vipArrived`, `vipThanks`, `vipGone` are toasts (5-word cap); `shopNameVipGuest` and `shopDescVipGuest` stay English in both tables (Creator Hub text).

## 2026-12-04 — implementer: CM2-BUS rulings (plan docs/plans/CM2-BUS.md; behaviour OWNER DECIDED 2026-12-03, values PROVISIONAL)
- One bus (`Bus_<n>`, 14 x 4.6, `Vehicles/VillageBus` art, plain-Part fallback) drives the traffic loop as one more record in the TRAFFIC driver; it stops once per direction downstream of every lot on its lane: eastbound x 176 (serves plots 4-6), westbound x -176 (plots 1-3), dwells 8 s and the next bus starts 5 s after it left the map. No arrival passes a stop before turning in; two cars queued behind a dwelling bus stay clear of every merge and crossing window (headless test).
- Vehicles carry a length: two vehicles keep (a + b) / 2 + Gap apart, and a longer vehicle counts in a Cross or Merge window widened by half its extra length; cars alone behave as before.
- 1 in 3 due arrivals (`ShareEvery`) of an eligible lot (tutorial Done, plot facing a stop) waits for the bus instead of a car (at most 2 per lot, back to a car after 120 s). At a stop up to 3 passengers get off for the lots it serves, walk from the bus door via the sidewalk and the gate, buy like any customer, carry the tree back to the stop and leave on the next bus (stranded after 150 s).
- A passenger claims no parking space (runtime walker set) and makes no order: its sale reviews at once from its queue time and counts as a loaded order. Money moves only in `npcSettle`; no new remote, no schema change.
- The bus runs only while traffic is on, `Traffic.Bus.Enabled` and the traffic mode is `road`; the runtime switch (`trafficEnable`, `trafficMode`) tells the customers at once, and a bus on the road when it turns off is removed. Playtests run with traffic off (preflight); step 103 `BUS_ROUTE` turns it on itself and leaves it off.
- Amendment 1 (planner-high, 2026-12-04; Studio full run on 8ffc1e2: FAIL 103 (g) `trafficLoad fallbacks 1`): a fallback under the design load with the bus is a defect, no tolerance (TRAFFIC A3, step 101 (e), 103 (g): fallbacks 0). A dwell is bounded, not a deadlock: as Amendment 4's queued exit, its time does not count toward deadlock timeouts, so while the bus dwells the `waitSince`, `stuckSince` and `exitWaitStart` timers of every other vehicle pause (no bus: identical). Fallback log entries carry `kind`, `busState`, `busLeftAgo` and, from `trafficLoad`, `stage` (`load` / `drain`); steps 101 (e), 103 (f) and (g) print them in one format.

## 2026-12-03 — implementer: CM2-TRAFFIC road traffic (plan docs/plans/CM2-TRAFFIC.md; behaviour OWNER DECIDED 2026-11-28 (d), values PROVISIONAL)
- Cars enter at the west end of the approach road and leave there too (west exit): the road ends at the square, so there is no east exit; north-side cars loop round the village tree first.
- Keep right: eastbound z +5, westbound z -5. Plots 4-6 turn right in from the near lane; plots 1-3 turn left from the far lane across the near lane (Cross grant); every exit backs out onto the near lane.
- Supplier truck start depth 66 -> 58 (off the near lane and every car leg).
- Ambient traffic (4 cars) is server-side, like the customer cars; no client-side traffic.
- Playtests run with traffic off (preflight `trafficEnable false`, Amendment 4); step 101 `TRAFFIC_ROAD` turns it on in `road` mode and checks the off path too. Switch `GameConfig.Traffic.Enabled` (false = the old 2-s drive; the passers-by square loop falls back too).
