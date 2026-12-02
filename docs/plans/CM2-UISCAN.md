# CM2-UISCAN — Clear the 9 pre-existing `ui_scan` hits

Written by: `planner` (Opus 5.5, medium), 2026-12-02, to settle the implementer's stop (`UiTheme.ArtTint = Color3.new(1, 1, 1)` aborts the headless lune run: `Color3` is nil there).
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
`lune run tests/tools/ui_scan.luau` prints 0 hits with no visual change.

## Source of truth
Backlog item 21a CM2-UISCAN (`docs/CLAUDE_BACKLOG.md`); scanner `tests/tools/ui_scan.luau` (literal patterns are checked only in `src/client`; `src/shared/UiTheme.lua` is checked only for `rbxassetid`).

## Implementer tier
Tier: S. Reason: client constants and one palette entry; no schema, money or remote change.

## Skill checks
- Player-visible values come from `UiTheme`; no literal `Color3`, font or `TextSize` in `src/client` (scanner rule).
- `UiTheme` stays pure (no Roblox globals such as `Color3`, `Enum`, `Instance`): the headless runner requires it.
- No visual change: every replacement is numerically identical.

## Decision (the open question)
Option (b) through the existing palette, not a new mechanism: `ArtTint` becomes an RGB tuple entry in `UiTheme.Colors`; UiKit's existing loop (`UiKit.lua:48-52`) turns it into `UiKit.Colors.ArtTint` (a `Color3`). Why: UiTheme stays pure; no literal in `src/client`, so the scanner needs no whitelist; `Color3.fromRGB(255, 255, 255)` equals `Color3.new(1, 1, 1)` exactly. Options (a) local `Color3.new` constant in UiKit would itself be a scanner hit; (c) a `Color3` stub in the runner is rejected.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | remove the `UiTheme.ArtTint = Color3.new(1, 1, 1)` line and its comment; add the palette entry below |
| `src/client/UiKit.lua` | Change | the 5 uses `UiTheme.ArtTint` → `colors.ArtTint` |

Already applied by the implementer and kept unchanged: `UiTheme.TextSize.GoalMin = 10`; SupplierTab `:177` → `UiTheme.TextSize.Title`, `:313` → `UiTheme.TextSize.Body`; UiController `:175` → `UiTheme.TextSize.GoalMin`; `UiKit.hitArea` and UiController's `signTap = UiKit.hitArea(hud, "SignTap")`.

## Data and config
In `UiTheme.Colors`, directly after `Snow = { 255, 255, 255 },`:
```lua
	-- Untinted image colour for art icons (CM2-UISCAN).
	ArtTint = { 255, 255, 255 },
```

## Steps
1. `UiTheme.lua`: delete the two lines `-- Untinted image colour for art icons (CM2-UISCAN).` and `UiTheme.ArtTint = Color3.new(1, 1, 1)` (around line 260-261); add the `ArtTint` entry above.
2. `UiKit.lua`: replace `UiTheme.ArtTint` with `colors.ArtTint` at the 5 sites (currently lines 1115, 1125, 1219, 1272, 1351). `colors` is the module-level local defined at line 48, so it is in scope.
3. `grep -rn "UiTheme.ArtTint" src tests` must return nothing.

## Tests (headless)
No new test. Existing headless suite must pass (the run no longer aborts on `UiTheme.lua`).

## Playtest (Studio, via playtester)
None (no visual change; queue no playtest).

## Acceptance
- `lune run tests/tools/ui_scan.luau` prints `[UI-SCAN] 0 hit(s) ...` and exits 0.
- `lune run tools/check.luau` PASS (stylua, selene, headless, rojo build).
- Every replaced value numerically identical (white tint, 22, 15, 10; `hitArea` properties as the backlog entry lists).

## Out of scope
Merging `ArtTint` with `Snow` (same value, different meaning); any scanner change.
