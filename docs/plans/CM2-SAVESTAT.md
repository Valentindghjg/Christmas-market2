# CM2-SAVESTAT — Save cards show day, cash and rating

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester` (Haiku 5.5). Reviewed and committed by: `reviewer` (Sonnet 5.5, high). Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Each save card in the join save panel shows "Day N · $cash · ★ rating" from a summary the server keeps in the player profile, without loading the save.

## Source of truth
- Backlog CM2-SAVESTAT (a)–(d); PRODUCT_SPEC "Join flow" (2): "region only if the save already stores it"; PRODUCT_SPEC "Unlimited saves per player … No region field"; `docs/UI_REFERENCE_LAYOUT.md` save card.
- **D1 region:** saves store no region, so the summary has none and the line never shows one (spec rule above; no owner decision).
- D2 written for every team member (the save's `members`). D3 writes are queued and flushed by a pass, never inside a company save.

## Implementer tier
Tier: L. Reason: player-profile schema version bump with migration and new server-side profile writes (DataStore) from the save path.

## Skill checks
- data: versioned schema; migrate, then validate; the migration is idempotent and never touches an unknown version (v99 stays untouched).
- data: writes only through `_updateProfile` (UpdateAsync transform, re-run safe).
- data: primitives only; summary fields finite integers in fixed ranges, exact key set.
- data/server-data: DataStore budget: writes throttled per save, backfill reads capped.
- security: summaries computed on the server from live state; no client value reaches the profile; no new remote.
- networking: existing `Save.List`/`Save.Hold` responses; the client validates `row.summary` before use.
- gui: uses the card's existing `Stats` row (no layout change); the "elsewhere" line keeps priority.
- localization: keys only, en + de, ≤ 6 words (HINT class).
- collaboration: migrations are part of the assignment (SKILLS_POLICY conflict 2).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/SaveSummary.lua` | New | Pure summary type: `isValid`, `equal`, `copy`; no requires |
| `src/shared/BusinessState.lua` | Change | `BusinessState.summaryOf(state)` |
| `src/shared/SaveProfile.lua` | Change | `VERSION = 2`, `migrate`, entry `summary`, `summaryBackfill`, `listView` rows carry `summary` |
| `src/shared/GameConfig.lua` | Change | four keys in `GameConfig.Saves` |
| `src/server/Services/SaveSlotShared.lua` | Change | `storedProfile` migrates before it validates |
| `src/server/Services/SaveSlotService.lua` | Change | open migrates; backfill mark; summary queue, flush, backfill |
| `src/server/Services/PersistenceService.lua` | Change | `peekSummary(companyId)` (read only) |
| `src/server/Services/CompanyStateService.lua` | Change | `setSavedHandler`; call it after each successful save |
| `src/server/main.server.lua` | Change | wire handler, flush pass, shutdown flush |
| `src/client/SavePanel.lua` | Change | card `Stats` shows the summary |
| `src/shared/Localization.lua` | Change | keys `saveRowStats`, `saveRowStatsNew` (en, de) |
| `tests/studio/Cases/SaveSummary_Test.lua` | New | headless tests below |
| `tests/studio/Cases/SaveProfile_Test.lua`, `PlayerSettingsService_Test.lua`, `Localization_Test.lua` | Change | see Tests and step 11 |
| `tests/studio/Playtest/Steps/Saves.lua`, `Support/Saves.lua` | Change | step `82 SAVE_SUMMARY`, `ctx.SAVE_SUM` |
| `docs/TECHNICAL_ARCHITECTURE.md`, `docs/TEST_PLAN.md` | Change | step 13 |

## Data and config
Summary (profile entry field `summary`, optional): `{ day: integer 1..SaveSummary.MAX_DAY, cash: integer 0..SaveSummary.MAX_CASH, ratingTenths: integer 10..50 | nil }`, no other keys. `SaveSummary.MAX_DAY = 100000`, `SaveSummary.MAX_CASH = 1e12`.

Profile v2 = v1 plus: entry `summary` (nil = unknown, card hides the line); profile `summaryBackfill` (nil = done, or `"Pending"`). `SaveProfile.new` writes `profileVersion = 2`, no `summaryBackfill`.

Migration v1 → v2 (`SaveProfile.migrate`, in-transform, pure): set `profileVersion = 2`; if `#saves > 0` set `summaryBackfill = "Pending"`; nothing else changes. The backfill from save data runs later outside the transform (step 6), because a transform must not yield.

`GameConfig.Saves` additions (all PROVISIONAL, CM2-SAVESTAT):
| Key | Value | Meaning |
|---|---|---|
| `SummaryWriteSeconds` | 300 | min. gap between non-final summary writes of one save |
| `SummaryWritesPerPass` | 20 | profile writes per flush pass at most |
| `SummaryBackfillReads` | 10 | company reads per user backfill (most recently played first; the rest stay empty until played) |
| `SummaryBackfillUsersPerPass` | 3 | users backfilled per pass |

## Steps
1. **`SaveSummary.lua`** (new, `--!strict`, no requires): `export type Summary = { day: number, cash: number, ratingTenths: number? }`; `isValid(value: unknown): boolean` (table, only keys `day`, `cash`, `ratingTenths`, each a finite integer in its range, `ratingTenths` nil allowed); `equal(a: Summary?, b: Summary?): boolean` (both nil → true; field-wise); `copy(s: Summary): Summary`.
2. **`BusinessState.summaryOf(state): SaveSummary.Summary?`**: `day = state.dayCycle.day`, `cash = state.cash`, `ratingTenths = Reviews.ratingTenths(state)` when `type(state.reviews) == "table" and type(state.reviews.recent) == "table"`, else nil; returns the table only if `SaveSummary.isValid` holds, else nil. Requires `SaveSummary`.
3. **`SaveProfile`**: `VERSION = 2`; `validEntry` adds `entry.summary == nil or SaveSummary.isValid(entry.summary)`; `validate` adds `profile.summaryBackfill == nil or profile.summaryBackfill == "Pending"`; new `SaveProfile.migrate(stored: any): (any?, boolean)`: non-table → `(nil, false)`; version 2 → `(stored, false)`; version 1 → mutate as in "Data", `(stored, true)`; any other version → `(nil, false)` without touching it. `listView` rows add `summary = if entry.summary ~= nil then SaveSummary.copy(entry.summary) else nil`.
4. **`SaveSlotShared.storedProfile`**: `stored == nil` → `ProfileUnavailable` (unchanged); then `local current = SaveProfile.migrate(stored)`; `current == nil or not SaveProfile.validate(current)` → `ProfileCorrupt`; return `current`. Every later transform then writes v2.
5. **`SaveSlotService:_openProfile`** first transform: replace `if not SaveProfile.validate(stored)` by `local migrated, changed = SaveProfile.migrate(stored)`; nil or invalid → `(nil, false, "ProfileCorrupt")`; continue with `migrated`; the existing `legacySaveId` branch returns `(migrated, true)`; the final return becomes `(migrated, changed)`. After the legacy block, before caching: `if profile.summaryBackfill == "Pending" then self._backfillDue[userId] = true end`.
6. **`SaveSlotService` new state** (in `new`): `self._summaryQueue = {}` (companyId → `{saveId, summary, userIds, final}`), `self._summaryWritten = {}` (companyId → `{at, summary}`), `self._backfillDue = {}` (userId → true). New methods (in `SaveSlotService.lua`, section "Save summaries (CM2-SAVESTAT)"):
   - `noteSaved(companyId: string, summary, userIds: { number }, final: boolean)`: never yields. `saveIdOf(companyId)` nil or `SaveSummary.isValid(summary)` false → return. Stores `{saveId, summary = copy, userIds = table.clone(userIds), final = final or (previous and previous.final)}`.
   - `flushSummaries(force: boolean?): (boolean, number, number)` → `(failures == 0, written, failures)`. Companies in sorted order; per entry: equal to `_summaryWritten[c].summary` → drop (and clear `_summaryWritten[c]` when final); not final, not force and `clock - at < SummaryWriteSeconds` → keep queued; else drop from the queue, `_writeSummary` for each user, then `_summaryWritten[c] = nil` if final else `{at = clock, summary}`. Stop taking new entries once `written >= SummaryWritesPerPass` (unless force). Then up to `SummaryBackfillUsersPerPass` users of `_backfillDue` (sorted) through `_backfill`.
   - `_writeSummary(userId, saveId, summary): boolean` via `_updateProfile`: `storedProfile`; entry missing or `equal` → `(current, false)`; else `entry.summary = copy`, `(current, true)`. Failure → `warn("[ChristmasMarket2] summary write for %d failed: %s")`, false (dropped; the next save queues again).
   - `_backfill(userId): boolean`: profile `self._profiles[userId]` nil → clear due, return true. Take the `SaveProfile.listView(profile)` rows whose stored entry has `summary == nil`, first `SummaryBackfillReads`; for each `self._persistence:peekSummary(companyIdOf(saveId))`: error → keep due, return false (no write); nil → skip (unreadable stays empty). Then one `_updateProfile`: `storedProfile`; `summaryBackfill ~= "Pending"` → `(current, false)`; set each found summary on entries still present with `summary == nil`; `summaryBackfill = nil`; `(current, true)`. Success or a refusal other than `ProfileUnavailable` clears due.
7. **`PersistenceService:peekSummary(companyId: string): (SaveSummary.Summary?, string?)`**: `self:_retry(function() return self._store:GetAsync(self:_key(companyId)) end)`; failed → `(nil, "LoadFailed")`. Record not a table, `_deletedAt` or `_migratedTo` set → `(nil, nil)`. Else `pcall` over `BusinessState.migrate(deepCopy(record), companyId, record.ownerUserId)` then `BusinessState.summaryOf`; any error or nil → `(nil, nil)`. Never writes.
8. **`CompanyStateService`**: `setSavedHandler(handler: (companyId: string, summary: any, userIds: { number }, final: boolean) -> ())` stored as `self._saved`. In `_save` after `session.lastSavedAt = …`: if `self._saved` then `summary = BusinessState.summaryOf(session.state)`; if non-nil, `userIds` = numeric keys of `session.state.members` (`tonumber`, sorted), `pcall(self._saved, companyId, summary, userIds, session.unloading == true)`, `warn` on error. Handler must not yield (comment).
9. **`main.server.lua`**: after `saveSlots` is built: `companies:setSavedHandler(function(companyId, summary, userIds, final) saveSlots:noteSaved(companyId, summary, userIds, final) end)`; beside the "save flush" pass: `every(config.SaveFlushSeconds, "save summaries", function() return saveSlots:flushSummaries() end)`; in `BindToClose`, after the `pendingCount` wait loop and before leaderboards: `pcall(saveSlots.flushSummaries, saveSlots, true)`.
10. **`SavePanel.lua`** card: local `summaryText(summary: any): string?`: `SaveSummary.isValid` false → nil; `cash = UiTheme.formatMoney(summary.cash)`; with `ratingTenths` → `localizedFormat("saveRowStats", summary.day, cash, string.format("%.1f", summary.ratingTenths / 10))`, else `localizedFormat("saveRowStatsNew", summary.day, cash)`. `stats.Visible = row.elsewhere == true or text ~= nil`; the elsewhere branch is unchanged and wins; else set `stats.Text = text`.
11. **Localization** (en / de): `saveRowStats = "Day %d · $%s · ★ %s"` / `"Tag %d · %s $ · ★ %s"`; `saveRowStatsNew = "Day %d · $%s"` / `"Tag %d · %s $"` (· is U+00B7). Add both to `HINT_KEYS` in `Localization_Test`.
12. **Playtest step** `82 SAVE_SUMMARY` (needs `"02a"`, `Steps/Saves.lua`, header comment updated): `deleteLeftover(SAVE_SUM)`; create `SAVE_SUM = "Playtest Sum"` (`ctx.SAVE_SUM` in `Support/Saves.lua`); `playSave` it; `orderTrees(R.userId, 1)`; `playSave(ctx.saveA)` (final save of Sum); `poll` ≤ 40 s until `findSave(SAVE_SUM).summary` exists; check `cash == StartingCash - UNIT_PRICE`, `day >= 1`, `ratingTenths == nil`. Not deleted (the client reading uses it; the next run removes it as leftover). Returns `"Sum day D cash C"`.
13. Docs: TECHNICAL_ARCHITECTURE, one line under the stores table (~line 96): "Profile v2 (CM2-SAVESTAT): entry `summary {day, cash, ratingTenths?}`, `summaryBackfill`; written by `flushSummaries`"; TEST_PLAN: step 82 in the full list, full = 82 steps.

## Tests (headless)
New file `tests/studio/Cases/SaveSummary_Test.lua`; build the service like `JoinFlow_Test` `setup` (fake stores; add `GetAsync` and a `failGets` counter to the company fake store; wire `env.companies:setSavedHandler(...)` to `env.service:noteSaved`).
| Test name | Asserts |
|---|---|
| `isValid accepts summaries and rejects bad fields` | ok: `{day=3,cash=1615,ratingTenths=45}`, `{day=1,cash=0}`; bad: day 0, 1.5, cash −1, NaN, inf, 1e13, rating 9 and 51, extra key, string |
| `summaryOf reads day, cash and rating` | `BusinessState.new`, day 4, cash 777, `reviews.recent = {5,4}` → `{4,777,45}`; no reviews → `ratingTenths` nil; cash −1 → nil |
| `migrate turns v1 into v2 once` | v1 with 2 entries → v2, changed true, `summaryBackfill "Pending"`, entries deep-equal; second migrate changed false, unchanged; v1 without saves → no `summaryBackfill`; v99 → nil, input unchanged |
| `open migrates a stored v1 profile without loss` | stored v1 (2 entries with `lastPlotId`, `daily`, `musicVolume`, `tutorialOffered`) → after `openProfile` stored v2, every old field equal, validate true |
| `backfill fills readable saves and leaves an unreadable one empty` | record A valid (day 5, cash 900), record B `{schemaVersion = 999}`; `flushSummaries()` → A `{5,900}`, B nil, `summaryBackfill` nil; company store writes 0 and B unchanged; second flush → no profile write |
| `a failed read keeps the backfill pending` | `failGets` > retries → profile unchanged, still `"Pending"`; next flush fills |
| `a save writes the summary for every member` | Duo save with a member (as `CoopSave_Test`), order, `flushDirty(true)`, `flushSummaries()` → both profiles' entries have the live cash and day 1 |
| `non-final writes are throttled, the final one is not` | second dirty save within 300 s → no write; `leave(USER, true)` → written at once; equal summary → no write |
| `List and Hold rows carry the summary` | after the leave: `Save.List` and `Save.Hold` rows of the save have `summary` equal to the stored one; a save without summary has none |
Changed: `SaveProfile_Test` (`VERSION` 2), `PlayerSettingsService_Test` (`profileVersion == SaveProfile.VERSION`). Expected: 975 + 9 = **984/984**.

## Playtest (Studio, via playtester)
Instance `230fae60-3e4c-464e-9e11-822d761af053`. Act only through `execute_luau` hooks; never mouse input; never save the place.
0. Preflight: compare the Studio `Source` sizes of every changed script with disk (Rojo once dropped an update, 2026-12-01); a stale copy → set its Edit `Source` to the disk content. Read client `workspace.CurrentCamera.ViewportSize`: 1x1 (PC-22) → desktop and phone layout readings and `probe ""` are BLOCKED and go to "Studio-Test ausstehend"; data readings still run.
1. Server: `StudioTestHook:Invoke("runPlaytest", { mode = "smoke", only = { "82" } })` → smoke PASS and `82 SAVE_SUMMARY` PASS with day and cash in its line.
2. Rejoin: stop and start Play with the Studio MCP play control (not mouse input). In the Client datamodel: `LocalPlayer.StudioJoinHook:Invoke("listPanel", {})` → `ok`.
3. Read under PlayerGui the card `Card_<Sum saveId>`: `Stats.Visible == true`, `Stats.Text == "Day <D> · $<formatMoney(StartingCash − UNIT_PRICE)>"`; a save with reviews shows `★ x.y`; a card of a save never played since the update may be empty (allowed).
4. Layout (only if the viewport is real): desktop and phone 844x390 screenshots of the panel, `StudioUiHook:Invoke("probe", "")` 0 problems.

## Acceptance
- Checks: `lune run tools/check.luau` PASS (stylua, selene, headless 984/984, rojo build).
- (a)/(b) The headless tests above PASS (version 2, member writes, lossless migration, idempotency, unreadable save, Hold rows).
- (c) The card `Stats` line shows the summary through `saveRowStats`/`saveRowStatsNew` (≤ 6 words); save names stay player text.
- (d) Studio: step 82 PASS and the card shows the new day and cash after a rejoin; layout screenshots and `probe ""` 0, or BLOCKED by PC-22 and queued.

## Out of scope
- Region on the card (no region field, PRODUCT_SPEC); the in-game "Saves" list (`SavePicker.client.lua`, KID3c look) does not show the summary.
- Refreshing an open panel when a backfill finishes (the next List/Hold shows it).
- Rollout note (owner's publish): old-build servers reject v2 profiles as `ProfileCorrupt`; publish with "restart servers for updates".
