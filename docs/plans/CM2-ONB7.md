# CM2-ONB7 — Other players visible

Rule: everything below is decided; anything missing → the implementer stops and reports.

## Goal
Every occupied lot sign also shows the lot's HQ level, and a fifth board on the village square lists the top 5 lots on this server (live, no DataStore), with a "You" row.

## Source of truth
Backlog CM2-ONB7 (`docs/BACKLOG_LATER.md`) (a)-(c); DECISION_LOG 2026-11-29 onboarding B (8); PRODUCT_SPEC (B) "other players visible". Existing: lot sign CM2-G15, square boards CM2-G12b.
Planner rulings (minor gameplay/technical):
- (R1) The sign already shows filtered name, rating and likes; ONB7 adds the **HQ level** line as "level".
- (R2) (b) goes on the **square**, not the HUD (phone HUD at its 20 % limit, CM2-UIHALF): a fifth `Props/LeaderboardBoard` (existing art) `Board_Village`, drawn by `Leaderboards.client.lua`.
- (R3) Value = lifetime revenue (`state.revenue`); ties by company ID. Name = `WorldService.lotSignName` (filtered); nil → the existing unknown text. Only live companies with a plot.
- (R4) No save field, bump, remote or DataStore; `Village` stays out of `Leaderboards.Keys` (drives DataStore writes).

## Implementer tier
Tier: M. Reason: server publish loop, world sign and client board across several scripts; no saves, money, inventory or remotes.

## Skill checks
- security: board names only from `WorldService.lotSignName` (filtered text), never `state.saveName`; no client input read anywhere.
- networking: no new remote; state reaches clients only through replicated attributes (`ReplicatedStorage.Leaderboards.Village`, player `LbVillageValue`/`LbVillageRank`, sign label attributes).
- gui: board and sign are SurfaceGuis (as the four boards and the sign); no new ScreenGui box; desktop 1920x1080 and phone 844x390 probe 0 (unchanged HUD).
- gui/ui_scan: no literal `Color3`, font or `TextSize` in `src/client`; sizes from `UiTheme`.
- localization: text through keys `boardVillage`, `lotSignHq` (en + de); `AutoLocalize = false` kept on the new label like `Rating`.
- performance: one 10 s pass over ≤ 6 companies; set attributes only on change.
- luau: `--!strict`; ranking pure in `LeaderboardView`; NaN/negative values dropped (`x ~= x`).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | 3 keys inside the existing `GameConfig.Leaderboards` table (after `NameMaxLength`) |
| `src/shared/LeaderboardView.lua` | Change | `villageRanking`; `valueText` Village case |
| `src/shared/MapLayout.lua` | Change | 5th entry in the `boards` list of `fixedPieces` |
| `src/shared/Localization.lua` | Change | 2 keys per locale |
| `src/server/Services/CompanyStateService.lua` | Change | step 3 |
| `src/server/Services/WorldService.lua` | Change | step 4 |
| `src/server/main.server.lua` | Change | step 6 |
| `src/client/WorldLabels.client.lua` | Change | step 5 |
| `src/client/Leaderboards.client.lua` | Change | step 7 |
| `tests/studio/Cases/{LeaderboardView,MapLayout,CompanyStateService}_Test.lua` | Change | tests below (new `t.test` blocks appended at the end of each file) |
| `tests/studio/Playtest/Steps/Leaderboards.lua` | Change | step 63b |
| `tests/studio/Playtest/Steps/Map.lua` | Change | `BOARD_KEYS` gains `"Village"` |
| `docs/{TECHNICAL_ARCHITECTURE,GAME_DESIGN,TEST_PLAN,DECISION_LOG}.md` | Change | one line each: village board, step 63b, R1-R4 |

**Shared with ONB4/ONB5 (land first):** `GameConfig.lua` (they add top-level `Goals`/`ReturnHooks`; ONB7 only inside `Leaderboards`), `Localization.lua` (ONB7 inserts after `boardRobuxSpent` and `lotSignLikes`), `CompanyStateService(.lua/_Test)` (ONB4: dispatch, `onboarding` asserts; ONB7: `getLotSignView`, one test appended). `run.luau` and `RunPlaytest.lua` untouched.

## Data and config
`GameConfig.Leaderboards`: `VillageKey = "Village"`, `VillageTopCount = 5` (backlog), `VillageRefreshSeconds = 10` (PROVISIONAL). No save fields.
Localization: `boardVillage` en "Top lots here" / de "Beste Plätze hier"; `lotSignHq` en "HQ level %d" / de "HQ-Stufe %d".

## Steps
1. **LeaderboardView**: `export type VillageEntry = { id: string, name: string?, value: number }`; `LeaderboardView.villageRanking(entries: { VillageEntry }): { { id: string, rank: number, name: string?, value: number } }` — drops entries whose `id` is not a string or whose value is not finite or < 0; sorts value descending, then `id` ascending; `rank` = position (1..n); keeps every entry (no cut). `valueText("Village", v)` → `"hudCash", UiTheme.formatMoney(v)` (branch before the Robux fallback).
2. **MapLayout** `fixedPieces` boards list: append `{ key = "Village", x = 270, z = 0, yaw = 90 }` (east side, faces the village tree at x 235); the loop sets `textKey "boardVillage"`.
3. **CompanyStateService:getLotSignView**: `local view = Reviews.signView(session.state); view.hqLevel = Progression.hqLevel(session.state); return view`.
4. **WorldService**:
   - `signFace`: line splits become Name 0.04-0.40, Rating 0.40-0.60, new `Level` 0.60-0.79 (`signLine(frame, "Level", 0.60, 0.79, "DarkText")`, `TextSize = tokens.lineTextSize`, `AutoLocalize = false`, `LabelKind = "LotSignLevel"`), Likes 0.79-0.98.
   - `LotSignView` gains `hqLevel: number`.
   - `setLotSign`: also requires the `Level` TextLabel (missing → `return false`, as the others). nil view: `Active` false, `HqLevel` nil, `Text = ""`. Else `Active` true, `HqLevel = view.hqLevel`, `Text = string.format("HQ level %d", view.hqLevel)`; attributes before Text.
5. **WorldLabels.client.lua** `localizeLabel`: `elseif kind == "LotSignLevel"`: not `Active` → `Text = ""`; else `UiKit.localizedFormat("lotSignHq", number(label, "HqLevel"))`. (`isLiveLabel` already matches the prefix.)
6. **main.server.lua**:
   - `refreshLotSign` adds `hqLevel = current.hqLevel` to the view.
   - `setProgressionChangedHandler`: last line `refreshLotSign(companyId)`.
   - New `local function publishVillage()` after `refreshLeaderboards`: for each `companies:liveCompanyIds()` with `plots:getPlot(id)` and `companies:leaderboardFigures(id)` → entry `{ id, name = WorldService.lotSignName(plotId), value = figures.revenue }`; `ranking = LeaderboardView.villageRanking(entries)`; publish the first `VillageTopCount` as `{ rank, name, value }` JSON on `leaderboardFolder:SetAttribute(VillageKey, json)` when it differs from the last published string; per player: `id = saveSlots:activeCompanyId(player.UserId)`, its ranking row → `LbVillageValue = value`, `LbVillageRank = rank`, none → `nil` and `0` (set only on change). Register `every(config.Leaderboards.VillageRefreshSeconds, "village board", function() publishVillage() return true, 0, 0 end)` next to the "leaderboard writes" loop. Require `LeaderboardView` from `Shared` if not yet required.
7. **Leaderboards.client.lua**: `local keys = table.clone(Config.Keys); table.insert(keys, Config.VillageKey)`; both `for _, key in Config.Keys` loops use `keys`; `newBoard(key, rowCount: number)` builds `rowCount` rows and puts the You row after them; called with `if key == Config.VillageKey then Config.VillageTopCount else Config.TopCount`.
8. Docs lines as in Files.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| LeaderboardView_Test | `villageRanking orders by value then id` | `{b 50, a 50, c 90}` → c 1, a 2, b 3 |
| LeaderboardView_Test | `villageRanking drops invalid values and keeps nil names` | NaN, -1, `math.huge` and a non-string id dropped; a nil-name entry kept with `name == nil` |
| LeaderboardView_Test | `valueText formats the village board as cash` | `valueText("Village", 1500)` == `"hudCash", UiTheme.formatMoney(1500)` |
| MapLayout_Test | `village board stands on the square facing the tree` | `Board_Village` piece: `boardKey "Village"`, `textKey "boardVillage"`, group `Square`; `CFrame.Angles(0, rad(yaw), 0).LookVector:Dot(Vector3.new(235 - x, 0, -z)) > 0`; `MapLayout.distance(footprint(board), footprint(p)) > 0` for every other piece of `MapLayout.pieces()` |
| CompanyStateService_Test | `lot sign view carries the HQ level` | `fakePersistence` service, `loadCompany("personal:7", 7)`: `getLotSignView` `.hqLevel == 1`; after `service._sessions["personal:7"].state.progression.hqLevel = 3` → 3; unknown company → nil |

If the MapLayout clearance assert fails at x 270, stop and report (the planner moves the board).

## Playtest (Studio, via playtester)
Studio **now** (world wiring). Smoke run + steps 63 and 63b; the "two players" are the real player and the shadow company (TEST_PLAN "Second player").
1. Step `63b` `VILLAGE_BOARD`, deps `{ "02", "03" }`, in `Steps/Leaderboards.lua` after step 63: `Map.Square.Board_Village` has one `Screen` BasePart and `LeaderboardKey "Village"`; `poll` ≤ 15 s until `ReplicatedStorage.Leaderboards:GetAttribute("Village")` decodes (`LeaderboardView.rows`) to ≥ 2 rows, ranks 1..n, values non-increasing; the real player's `LbVillageRank` in 1..#rows and `LbVillageValue` == the `value` of the published row with that rank (ranks ≤ 5); on `R.plotId` and `S.plotId` the sign front `Level` label has `Active == true` and `HqLevel == snap(userId).progression.hqLevel`.
2. `Map.lua` step: the title of `Board_Village` reads "Top lots here".
3. Screenshots: square (board readable) and a shadow lot sign, desktop and phone 844x390; UI probe 0 both.

## Acceptance
- Checks: `lune run tools/check.luau` PASS; expected count = the count after CM2-ONB5 lands **+ 5** (on today's base: 1124 + NET1's 23 + ONB4's + ONB5's + 5).
- (a) Occupied signs show name, rating, likes, "HQ level N"; free lots only "Lot available"; an HQ upgrade updates the sign.
- (b) `Board_Village` shows this server's top 5 by lifetime revenue plus "You", every 10 s; no DataStore writes.
- (c) Probe 0 desktop and phone; step 63b and the smoke run PASS.

## Out of scope
HUD board, per-day ranking, new art, `LeaderboardService` and the four global boards, `LotGateWorld`.
