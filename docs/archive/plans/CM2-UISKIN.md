# CM2-UISKIN — UI v2 chrome missing in Studio: diagnose, then make the skin preload bounded and reported

Written by `planner-high`; implemented by `implementer-opus`; playtested by `playtester`; reviewed and committed by `reviewer` (`cm2-task`).
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The festive chrome (wood frame, snow cap, garland, plaque) shows wherever its images load. When an image does not load, the UI keeps the flat look after a bounded retry, and the failure is reported with a reason. Probes name the fetch cause and any owner step.

## Source of truth
Owner report 2026-11-28 ("die Teile mit dem Schnee und den Lichterketten sind nicht da"). DECISION_LOG 2026-11-28 "UI v2 from Figma, static skins uploaded": pending, rejected or unloaded images fall back to the flat look with text, the ids live only in `UiAssets.lua`, and `ui_scan` stays 0 (precedent `MusicSettings.soundId`). Plans `CM2-VIBE4b/c/d`. RELEASE_CHECKLIST B1.1: the published place is 92354134900807. B1.6 ("no asset-permission list") is stale since VIBE4b.

## Diagnosis (code read, 2026-11-28)
**(a) The report and the stuck state.** `UiSkins.report()` puts every listed name that is not ready into `failed`, and `listed` is filled synchronously before `PreloadAsync`. So `done=false, ready=0, failed={}` means `listed` was empty. If the real client instance were stuck in `PreloadAsync`, the report would show `failed` with 54 names. If it had settled, it would show `done=true`. **The reading came from a second module copy:** a `require` from `execute_luau` runs in another VM and gets fresh state in which `start()` never ran. The real state is only reachable through `LocalPlayer.StudioUiHook:Invoke("skins","")`. The code still has real defects that the fix removes:
1. No timeout: one `PreloadAsync` over 54 strings blocks `done` and every `onReady` listener until the engine gives up.
2. No retry: a transient failure stays flat until rejoin.
3. The report cannot tell pending from failed and records no reason.
4. Readiness needs the callback `contentId` to match the input string exactly; any normalisation leaves pieces unready.
5. It preloads raw strings, not image-bearing instances (`roblox-gui`).

**(b) Fetch cause: open.** The four candidates are moderation pending (uploaded 2026-11-28 ~20:00Z), asset privacy or universe ownership, URI format, and string preload. `status` "ok" only means the API-key owner gets HTTP 200 from the Asset Delivery API. That proves neither moderation approval nor that a place may use the asset. AssetTypeId 1 (Image) makes a decal-id or URI mix-up unlikely. Probes P1–P6 below tell the candidates apart.

## Implementer tier
Tier: L. Reason: a bug whose cause is not yet known (fetch failure), plus a client concurrency/timer state machine.

## Skill checks
- gui: preload image-bearing instances (`ImageLabel` with `Image` set), not strings. Read `Enum.AssetFetchStatus` per asset. Only a bounded critical set, with timeout and fallback. A missing image gives a placeholder (flat look), never a collapsed or blank box.
- studio-mcp: blank images on new uploads are often asset privacy. Read the exact Output error first; do not re-upload or switch ids before the cause is known. Insertion grants and Open Use cannot be undone, so they are owner decisions.
- studio-mcp: `execute_luau` is stateless and runs in its own VM. Live client state comes only through `StudioUiHook`.
- luau: `--!strict`; no dependence on dictionary order (sort names); `if`-expressions, not `a and b or c`.
- tooling: Rojo is the truth; the probe GUI is a throwaway inside Play.
- collaboration: permission grants, Open Use and group re-upload are owner decisions (PC entry), not engineering steps.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/SkinPreload.lua` | New | Pure preload state machine, no services and no clock (headless-testable). |
| `src/client/UiSkins.lua` | Change | Drives SkinPreload: per-piece instance preload, round timeout, retries, Studio warning. |
| `src/client/UiKit.lua` | Change | `skinWith` listener only (line ~705). |
| `tests/studio/Cases/SkinPreload_Test.lua` | New | 10 tests. |
| `tests/headless/run.luau` | Change | `SkinPreload = "src/shared/SkinPreload.lua"` in `sourcePaths`. |
| `tools/ui/ui_assets.luau` | Change | `moderation` command (P6). |
| `docs/TEST_PLAN.md` | Change | One bullet in §3b (Step 6). |

## Data and config
`SkinPreload.Defaults = { maxAttempts = 3, attemptTimeout = 10, retryDelays = { 4, 15 } }` (seconds; PROVISIONAL). Worst case to settle: 10+4+10+15+10 = 49 s. The success case settles in round 1. No save data, remotes or `UiAssets.lua` changes. The kill switch `UiAssets.Enabled` stays.

## Steps
1. **`src/shared/SkinPreload.lua`** (`--!strict`):
   - `export type Status = "pending" | "ready" | "failed"`
   - `export type Config = { maxAttempts: number, attemptTimeout: number, retryDelays: { number } }`
   - `export type State = { config: Config, names: { string }, status: { [string]: Status }, reasons: { [string]: string }, answered: { [string]: boolean }, round: number, settled: boolean }`
   - `export type Report = { done: boolean, round: number, total: number, ready: number, pending: { string }, failed: { string }, reasons: { [string]: string } }`
   - `SkinPreload.new(names: { string }, config: Config?): State`. Dedupes and sorts names; all start `pending`; `round = 0`; `settled = (#names == 0)`; config defaults to `Defaults`.
   - `SkinPreload.beginRound(state): { string }`. Returns `{}` if settled. Otherwise `round += 1`, `answered = {}`, and returns the sorted pending names.
   - `SkinPreload.record(state, name: string, round: number, result: string): boolean`. Returns false if settled, the name is unknown, or the status is not `pending`. On `result == "Success"`: status `ready`, reason cleared, answered (any round: a late success counts). Otherwise, only if `round == state.round`: `reasons[name] = result`, answered. A stale non-success returns false. Returns true when the state changed.
   - `SkinPreload.roundComplete(state): boolean`. Every name still pending is answered this round.
   - `SkinPreload.endRound(state): number?`. Every pending, unanswered name gets `reasons[name] = "TimedOut"`. If nothing is pending, or `round >= config.maxAttempts`: pending names become `failed`, `settled = true`, return nil. Otherwise return `config.retryDelays[round]`, falling back to the last entry, then `0`.
   - `SkinPreload.isReady(state, name): boolean`.
   - `SkinPreload.report(state): Report`. `pending` and `failed` are sorted name lists; `reasons` is a copy; `done = settled`.
2. **`src/client/UiSkins.lua`**: rewrite the body; keep the header comment updated. Keep the public API `start`, `ready`, `content`, `onReady`, `report`, and add `isSettled(): boolean`.
   - At require time: `state = SkinPreload.new(<names of UiAssets.Pieces with UiAssets.content(name) ~= nil>)`.
   - `preloadOne(name, content, round)`: `task.spawn` a thread that makes `local label = Instance.new("ImageLabel")` with `label.Image = content` (not parented) and sets `local result = "NoStatus"`. Then `pcall(ContentProvider.PreloadAsync, ContentProvider, { label }, function(_, status) result = status.Name end)`; on a pcall error, `result = "Error"`. Then `label:Destroy()` and `SkinPreload.record(state, name, round, result)`.
   - `start()` runs once (the `started` flag). It spawns the loop: `names = beginRound(state)`; if empty, stop. Otherwise `preloadOne` each name, then poll `task.wait(0.1)` until `roundComplete(state)` or `os.clock() >= deadline` (`attemptTimeout`). Then `delay = endRound(state)`. If `delay == nil`, call `settle()` and stop. Otherwise call `fire(false)` and `task.wait(delay)`.
   - `fire(clear: boolean)`: `task.spawn` every listener. When `clear` is true, empty the list afterwards. `settle()` = `fire(true)` plus the warning below. If `state.settled` is already true at `start()`, call `settle()` at once.
   - `onReady(fn)`: if settled, `task.spawn(fn)`; otherwise append. Doc comment: "fn runs after every preload round (at most maxAttempts times) until the preload settles; at once if it already has."
   - `ready(name)` = `SkinPreload.isReady`. `content(name)` = `UiAssets.content(name)` if ready, else nil. `isSettled()` = `state.settled`. `report()` = `SkinPreload.report(state)` (round 0 means not started in this instance).
   - Warning: Studio only (`RunService:IsStudio()`), once, when settled with failures: `warn(string.format("[UiSkins] %d of %d skin pieces failed after %d attempts, flat look: %s", #failed, total, round, list))`. `list` is the first 8 `name=reason` pairs joined by `", "`, plus `", +N more"` when there are more than 8. No player-facing text, so no Localization key.
3. **`src/client/UiKit.lua` `skinWith`**: in the `onReady` callback, replace `value.waiting = false` with `value.waiting = not UiSkins.isSettled()`, so one listener serves all rounds. Change nothing else. All other `onReady` sites are idempotent re-layouts; they may run up to 3 times.
4. **`tools/ui/ui_assets.luau` `moderation`**: needs a session, like `status`. For each recorded piece with an `imageId`, request `GET Config.ASSETS_URL .. "/" .. imageId .. "?readMask=moderationResult"` with `x-api-key`.
   - On 200, decode it (`@lune/serde` json) and print `name: <moderationResult.moderationState>`.
   - Otherwise retry once with the `decalId` and print `name: <state> (decal)`; if that fails too, print `name: http <status>`.
   - Summary: `[UI] moderation: %d approved, %d reviewing, %d rejected, %d errors`. Add the usage line to the header and to `die`. Exit 0, or 2 without a key.
5. **`tests/headless/run.luau`**: add the `sourcePaths` entry.
6. **`docs/TEST_PLAN.md` §3b**: add one bullet after the "Known limit" bullet: "UI skins (CM2-UISKIN): read the client preload only through `Players.LocalPlayer.StudioUiHook:Invoke("skins", "")`. It returns `done, round, total, ready, pending, failed, reasons`. A `require` of `UiSkins` from `execute_luau` is a fresh copy and reports round 0."

## Tests (headless)
`tests/studio/Cases/SkinPreload_Test.lua`. Config = `Defaults`.
| Test name | Asserts |
|---|---|
| defaults | `Defaults.maxAttempts == 3`, `attemptTimeout == 10`, `retryDelays` = {4, 15} |
| empty list settles at once | `new({})` gives report `done == true`, `round == 0`, `total == 0`; `beginRound` returns `{}` |
| names deduped and sorted | `new({"b","a","a"})` gives `beginRound` = {"a","b"} and `total == 2` |
| all succeed in round 1 | both `record(...,1,"Success")` give `roundComplete` true; `endRound` nil; `done`, `ready == 2`, `failed` empty |
| bounded retry then failed | "a" fails in rounds 1, 2, 3: `endRound` returns 4, then 15, then nil; `failed == {"a"}`, `reasons.a == "Failure"`, `round == 3`, `isReady` false |
| retry recovers | Failure in round 1, Success in round 2: `endRound` nil, `ready == 1`, `failed` empty |
| unanswered becomes TimedOut | round 1, only "a" answered: `roundComplete` false; after `endRound`, `reasons.b == "TimedOut"`, `pending == {"b"}`, `done == false` |
| late success counts, late failure ignored | in round 2, `record(a,1,"Success")` returns true and "a" is ready; `record(b,1,"Failure")` returns false and the reason is unchanged |
| settled ignores records | after settling with "a" failed: `record(a,3,"Success")` returns false; "a" stays failed; `beginRound` returns `{}` |
| unknown name | `record("zzz",1,"Success")` returns false; `isReady("zzz")` false |
Expected headless count: baseline + 10 (896 on today's tree gives 906).

## Playtest (Studio, via playtester)
Smoke run plus the steps below (client-side, no runner IDs), `rojo serve` on the current build; name the Studio instance.

**Diagnosis probes** (record each verbatim; `W` = window_frame id 93823594315078):
- **P1 Context (Edit):** read `game.PlaceId`, `game.GameId`, `game.CreatorType.Name`, `game.CreatorId`, `StudioService:GetUserId()`, and `MarketplaceService:GetProductInfo(W).Creator` (`Id`, `CreatorType`).
- **P2 Real state (Client, Play, 60 s after join):** `HttpService:JSONEncode(Players.LocalPlayer.StudioUiHook:Invoke("skins",""))`.
- **P3 Render (Client):** ScreenGui `UiSkinProbe` in PlayerGui, four 100x100 ImageLabels: A `rbxassetid://W`, B `rbxthumb://type=Asset&id=W&w=420&h=420`, C `rbxthumb://type=AvatarHeadShot&id=<LocalPlayer.UserId>&w=150&h=150` (network control), D `http://www.roblox.com/asset/?id=W`. In a second call 15 s later, read `IsLoaded` of each and take a `screen_capture`. Then destroy `UiSkinProbe`.
- **P4 Preload variants (Client):** `PreloadAsync({"rbxassetid://W"})` and `PreloadAsync({<unparented ImageLabel with that Image>})`; record each callback status name.
- **P5 Output:** `get_console_output` lines containing `93823594315078`, `Failed to load`, `permission`, `authorized`, `moderat` or `403`, quoted exactly.
- **P6 Moderation (Bash, repo root):** `lune run tools/ui/ui_assets.luau moderation` (summary line, plus every non-Approved line).

**Reading the probes** (the planner applies this after the run):
| Observation | Cause | Next |
|---|---|---|
| P6 shows Reviewing | moderation pending | Owner: nothing to do but wait; re-run P2/P6 later. Flat look meanwhile. |
| P6 shows Rejected | moderation rejected | Engineering redraws the piece (follow-up task); owner: check Roblox notifications or appeal if wrongful. |
| Approved, A fails, P5 shows a permission error, P1 creator ≠ image creator or CreatorType Group | asset privacy / universe owner | PC entry: owner grants experience `GameId` access per image (Creator Hub → asset → Permissions → Experiences), or sets Open Use (irreversible), or provides a group API key so engineering re-uploads under the group. Owner picks. |
| Approved, A fails, P1 `PlaceId == 0` | unpublished local place | PC entry: open place 92354134900807 (File → Open from Roblox) and connect Rojo there; no publish. |
| D loads, A fails | URI format | Engineering follow-up: the generator's prefix; no owner step. |
| A loads, string preload in P4 fails | string preload | Fixed by this plan (instance preload); no owner step. |
| C fails too | Studio fetch broken | Owner: restart Studio or check the network. |

**Fix checks:**
1. P2 after the fix shows `done == true` within 60 s, `round` in 1..3, `total == 54`, `ready + #failed == 54`, and `pending` empty.
2. Output: exactly one `[UiSkins]` warning if `#failed > 0`, none if 0.
3. Chrome. Open the save picker (`SavePickerUI`). Open the Lot Manager (`StudioUiHook` `press` on `LotManagerButton`) and its `Tab_` buttons for Supplier and Land. For each of the three windows, read:
   - `FrameSkin` (ImageLabel, `IsLoaded`)
   - `SnowCap/SnowMid` (and `SnowLeft`, `SnowRight`)
   - `Garland` (only if the window `AbsoluteSize.X >= 320`)
   - `TitlePlaque` with an ImageLabel descendant (not compact)
   - every ImageLabel under the window with `Image ~= ""` has `IsLoaded == true`

   Take a `screen_capture` per window. A black capture (TEST_PLAN known limit) counts as BLOCKED for the visual check, and the numeric reading stands.
4. If `ready == 0` (images still failing): instead of 3, confirm the flat fallback. All three windows open with title text and buttons; 0 `FrameSkin`/`Garland`/`SnowMid` instances; no ImageLabel with `Image ~= ""` and `IsLoaded == false` under them.

## Acceptance
- Checks: `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` (baseline + 10, 0 failed), `lune run tests/tools/ui_scan.luau` 0 hits, `rojo build`.
- `src/client` holds no asset id or `rbxassetid` string; ids come only from `UiAssets.content`.
- The preload always settles (≤ 49 s worst case). Failures carry a reason in `report()`. The UI never shows a blank image box.
- Studio: probes P1–P6 recorded; fix check 1 or 4 PASS; fix check 3 PASS when `ready == 54`.

## Out of scope
- Granting permissions, Open Use, re-uploading or redrawing pieces, changing `UiAssets.lua` or the generator prefix: these follow from the probe table as separate tasks or PC entries.
- RELEASE_CHECKLIST B1.6, backlog and DECISION_LOG edits: the planner, after the probes.
