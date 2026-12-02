# CM2-ONB6 — Welcome gift for ad joiners

Written by: `planner-high` (Opus 5.5, medium), 2026-12-02. Pipeline: skill `cm2-task`.
**Status: BLOCKED at acceptance (c), owner decision open. Do not implement.** Per the backlog entry (c) and DECISION_LOG 2026-11-29 planner ruling (12), this plan stops at the launch-data check; the full plan (files, steps, tests) is written as an amendment once the owner has decided the trigger.

## Goal
Ad visitors get one cosmetic gift (our own decor; no cash, no boost) once per player, server-validated and idempotent, with a short "welcome gift" notice.

## Source of truth
- DECISION_LOG 2026-11-29 "repo cleanup first, then first-session onboarding overhaul": ad campaign fact (Ads Manager, goal "Qualify for Roblox Kids and Select", audience All Players, Fri 2026-12-04 21:00 CET to Sun 2026-12-06 21:00 CET); idea (12) "cosmetic, server-validated, once-per-player welcome gift for ad joiners via `GetJoinData().LaunchData`"; planner ruling (12) "whether the booked campaign carries launch data is checked in ONB6's plan; if it carries none, the gift's trigger is an owner decision".
- PRODUCT_SPEC top bullet "Cleanup, then first-session onboarding" (0e).
- `docs/CLAUDE_BACKLOG.md` CM2-ONB6 (a)-(d).

## Implementer tier
Tier: L. Reason: grants an inventory item and writes a once-guard into the saved profile (save data, inventory).

## Check (c): does the booked campaign carry launch data? Result: NO
| Evidence | Finding |
|---|---|
| DECISION_LOG 2026-11-29 (campaign fact) and the uncommitted owner edits in DECISION_LOG/PRODUCT_SPEC/CLAUDE_BACKLOG | The booking records goal, audience, credits and dates only. No launch data, deep link or custom link is recorded anywhere in the repo. |
| Roblox Ads Manager, sponsored-experience campaign (goal "Qualify for Roblox Kids and Select") | The ad sends the player to the experience's page / join with no advertiser-set `launchData`. As far as known, Ads Manager has no launch-data field for this campaign type (the owner can confirm in Ads Manager; a deep link with `launchData` exists only for links the owner shares himself). |
| `Player:GetJoinData()` fields | `SourceGameId`, `SourcePlaceId`, `Members`, `TeleportData`, `LaunchData`; there is no ad-source or referral field, so an ad joiner cannot be told apart from an organic joiner on the server. |
| Code today | `src/server/main.server.lua` reads `GetJoinData()` only for `TeleportData` (`noFreePlotJoin`, `crossServerJoin`); nothing reads `LaunchData`. |

Conclusion: an "ad joiners only" trigger via `LaunchData` cannot fire for this campaign. Planning stops here (entry (c)).

## Open owner decision: what triggers the gift
Options (planner recommendation first). Every option stays cosmetic, once per player (Roblox UserId, not per save), server time only, no paid product.
| Option | Trigger | Note |
|---|---|---|
| **A (recommended)** | Every player whose **first join to the game** (no prior profile) falls in the campaign window Fri 2026-12-04 21:00 CET (20:00 UTC) to Sun 2026-12-06 21:00 CET, server time, start inclusive, end exclusive. | Covers all ad joiners plus organic new players in the window; no client input, nothing to spoof. Window in `GameConfig.WelcomeGift` (PROVISIONAL). |
| B | Every new player, permanently (a plain welcome gift). | Simplest; not tied to the ad. |
| C | Only players with a fixed `LaunchData` value from links the owner shares himself (Discord, social). | Ad joiners get nothing; contradicts the goal. |
| D | Drop ONB6 or move it after RC8. | Frees time for CM2-STORM before the RC8 cut. |

Proposed "Für den Owner am PC" entry (the orchestrator files it; this planner was told to change only this file):
> **PC-27 Welcome gift: what triggers it (CM2-ONB6).** Problem: your Ads Manager campaign gives no launch data, so the game cannot recognise ad players. Choose: A = every new player in the ad window Fri 21:00 to Sun 21:00 CET gets the gift (recommended), B = every new player always, C = only links you share yourself, D = drop or postpone. Write in chat: "PC-27: A" (or B/C/D) and, for A/B, which decoration (or "planner picks"). Check: the chat has "PC-27: <letter>".

## Skill checks
(For the amendment; from SKILLS_POLICY rows "save schema" and "actions/remotes, inventory".)
- Grant only on the server after the profile is loaded and session-locked; the guard field and the item are written in the same profile update (one save, no double grant on rejoin or server hop).
- Versioned schema: new field gets a migration with a default; migration test.
- No new client remote for granting; the notice goes server to client through the existing notice path, text via a `Localization.lua` string key.
- If `LaunchData` is ever read (option C): pcall, type check string, length cap, exact match against a constant; never `JSONDecode` unbounded input.

## Files, Data and config, Steps, Tests
Deferred to the amendment after the owner decision. Fixed already, whatever the option:
- Once guard per player in the saved profile (field name, schema version and migration set in the amendment), item = one existing original decor item (the amendment names it), `GameConfig.WelcomeGift` holds the trigger values.
- Headless: trigger predicate (window edges for A), once guard (grant, regrant attempt, rejoin), migration default.

## Playtest (Studio, via playtester)
Studio now: **yes** once implemented (grants and save data, `cm2-task` step 3: test now, not queued). Steps (amendment fixes runner IDs):
1. Fresh test profile, trigger forced true through a server-side test seam (option A: fake server time inside the window; option C: injected join data, since Studio Play cannot set `LaunchData`) → the item is in inventory, the notice shows once, the guard field is set.
2. Rejoin / second save with the same player → no second grant, no notice.
3. Trigger false (time outside the window or other launch data) → nothing granted.
4. `runPlaytest {mode="smoke"}` PASS.
Notice screenshot: desktop viewport depends on PC-22 (open); phone reading depends on PC-14 (open) and goes to "Studio-Test ausstehend". Neither blocks steps 1-3 (no layout readings).

## Acceptance
- Now: plan stops at (c); owner decision filed as above.
- After the amendment: backlog CM2-ONB6 (a), (b), (d) with the chosen trigger in place of `LaunchData` (or with it, for option C); `lune run tools/check.luau` green with the count the amendment fixes.

## Out of scope
Cash, boosts or paid products; any ad attribution beyond what Roblox exposes; sending notifications (ONB5).
