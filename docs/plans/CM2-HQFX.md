# CM2-HQFX — Chimney smoke and warm interior light at the HQs

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The Hut (HQ 3) and Chalet (HQ 4) chimneys smoke, and every HQ art model (levels 1-4) glows warm inside. Client-only scenery, gated by distance and graphics quality like `Snow`.

## Source of truth
- Backlog entry CM2-HQFX in `docs/BACKLOG_LATER.md` (Accept (a)-(d)) and the planner ruling (HQART4) there.
- Attachments from the art builds: `ChimneySmoke` in `AlpineHut` and `MountainChalet`; `WarmLight` in all four (`assets/art/source/Buildings/*/asset.json` `requiredAttachments`). The HQ model is always named `StarterSalesTent` under `workspace.ChristmasMarketWorld.Plots.<PlotId>` (`LotArtWorld.hq`); the Part primitive fallback (`HqArtMode = "Primitive"`) has no attachments, so nothing happens there.
- Quality pattern: `Snow.client.lua` / `GameConfig.snowRate` (quality 0 = Automatic counts as full, 1-3 off). `StreamingEnabled = true` (default.project.json): parts can stream out, so the client rescans instead of caching.

## Implementer tier
Tier: M. Reason: new client world-wiring script with a periodic scan over streamed models plus a config block; no save, money, inventory or remote change.

## Skill checks
- performance: mobile budget for particles and lights; one cheap scan per `ScanSeconds`, no per-frame work; no lights with shadows.
- performance (streaming): a streamed-out part is parented to nil; never cache attachments, rescan with `FindFirstChild` each tick and tolerate nil.
- lighting: `PointLight.Shadows = false`; warm colour; do not touch `Lighting` or post effects.
- luau-core/patterns: `--!strict`; no connections left behind (effects are children of the attachment and die with the HQ model on upgrade).
- collaboration-mode: verify in a running game (Studio), never claim from code reading.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `GameConfig.HqFx` block after `GameConfig.Passersby`; `GameConfig.hqFxOn` after `GameConfig.stormSnowRate` |
| `src/client/HqFx.client.lua` | New | Scan, create and gate smoke and light |
| `tests/studio/Cases/GameConfig_Test.lua` | Change | 2 tests after "storm snow rate and budget" |
| `docs/MODEL_INTEGRATION.md` | Change | Bullet under "HQ art (CM2-13a)" |
| `docs/TEST_PLAN.md` | Change | One line next to the Passersby/Storm entries |

## Data and config
Insert after `GameConfig.Passersby = {...}` (all PROVISIONAL):
```lua
-- Chimney smoke and warm interior light at the HQ art (CM2-HQFX, client/HqFx.client.lua). All PROVISIONAL.
GameConfig.HqFx = {
	Enabled = true,
	Range = 200, -- studs from the camera to the attachment
	MinQualityLevel = 4, -- graphics quality 1 to 3 turns both off, as Snow
	ScanSeconds = 1,
	MaxEmitters = 6, -- one per plot at most
	MaxLights = 6,
	MaxParticles = 120, -- budget: MaxEmitters x Smoke.Rate x Smoke.LifetimeMax must stay within it
	Smoke = {
		Rate = 3,
		LifetimeMin = 4,
		LifetimeMax = 6,
		SpeedMin = 1.5,
		SpeedMax = 2.5,
		SizeStart = 1.2,
		SizeEnd = 4,
		TransparencyStart = 0.35,
		Rise = 1.5, -- world-space upward acceleration (studs/s^2)
		SpreadAngle = 12,
		Color = { 190, 190, 195 },
		Texture = "rbxasset://textures/particles/smoke_main.dds", -- Roblox built-in
	},
	Light = { Range = 14, Brightness = 1.4, Color = { 255, 196, 120 } },
}
```
Function after `GameConfig.stormSnowRate`:
```lua
-- CM2-HQFX: true when HQ smoke and light show for this quality level at this distance.
function GameConfig.hqFxOn(qualityLevel: number, distance: number): boolean
```
Returns false when `not HqFx.Enabled`, or `qualityLevel >= 1 and qualityLevel < HqFx.MinQualityLevel`, or `distance > HqFx.Range`; else true.

## Steps
1. GameConfig: add the block and function above verbatim.
2. `src/client/HqFx.client.lua` (`--!strict`, header comment naming CM2-HQFX and the Snow pattern):
   - Return at once when `not GameConfig.HqFx.Enabled`.
   - `RunService = game:GetService("RunService")`; `gameSettings = UserSettings():GetService("UserGameSettings")`.
   - `local function ensureSmoke(attachment: Attachment): ParticleEmitter`: returns the child `HqSmoke` if present, else creates a `ParticleEmitter` named `HqSmoke`: `Texture`, `Color = ColorSequence.new(Color3.fromRGB(table.unpack(Smoke.Color)))`, `Rate = Smoke.Rate`, `Lifetime = NumberRange.new(LifetimeMin, LifetimeMax)`, `Speed = NumberRange.new(SpeedMin, SpeedMax)`, `Size = NumberSequence.new(SizeStart, SizeEnd)`, `Transparency = NumberSequence.new(TransparencyStart, 1)`, `Acceleration = Vector3.new(0, Rise, 0)`, `EmissionDirection = Enum.NormalId.Top`, `SpreadAngle = Vector2.new(SpreadAngle, SpreadAngle)`, `Rotation = NumberRange.new(0, 360)`, `RotSpeed = NumberRange.new(-20, 20)`, `LightEmission = 0`, `LockedToPart = false`, `Enabled = false`, parent = attachment.
   - `local function ensureLight(attachment: Attachment): PointLight`: child `HqWarmLight` or a new `PointLight` named `HqWarmLight`: `Range`, `Brightness`, `Color` from `Light`, `Shadows = false`, `Enabled = false`, parent = attachment.
   - `local function scan()`: counters `emitters, lights = 0, 0`; `q = gameSettings.SavedQualityLevel.Value`; `camera = workspace.CurrentCamera` (none → return); `studioOff = RunService:IsStudio() and workspace:GetAttribute("HqFxStudioOff") == true`. Plots = `workspace:FindFirstChild("ChristmasMarketWorld")` → `FindFirstChild("Plots")` (nil → return). For each plot child, `hq = plot:FindFirstChild("StarterSalesTent")`; skip if not a Model. For each `hq:GetDescendants()` that `IsA("Attachment")`: name `ChimneySmoke` → `emitter = ensureSmoke(a)`, `want = not studioOff and GameConfig.hqFxOn(q, (a.WorldPosition - camera.CFrame.Position).Magnitude) and emitters < MaxEmitters`; if want, `emitters += 1`; `emitter.Enabled = want`. Name `WarmLight` → same with `ensureLight`, `lights`, `MaxLights`. Other names ignored.
   - Run `scan()` once, then `task.spawn` a loop `task.wait(ScanSeconds); scan()`; also `gameSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(scan)`.
   - `HqFxStudioOff` is a Studio-only toggle for the FPS comparison; it is ignored outside Studio.
3. `docs/MODEL_INTEGRATION.md`, under "HQ art (CM2-13a)", add: "- Effect attachments (CM2-HQFX): `ChimneySmoke` (AlpineHut, MountainChalet) gets the client smoke `HqSmoke`; `WarmLight` (all four) gets the client `PointLight` `HqWarmLight`, no shadows. Both client-only, within `GameConfig.HqFx.Range` and quality ≥ 4 (0 = Automatic counts as full). Art without them shows nothing; new HQ art keeps these names."
4. `docs/TEST_PLAN.md`, next to the CM2-PEDS / CM2-STORM lines: "- HQ effects (CM2-HQFX): headless `GameConfig_Test` +2 (budget, `hqFxOn` gate); Studio by the playtester in the client data model (no runner step; client-only instances): `HqSmoke`/`HqWarmLight` present and enabled at HQ 3/4, FPS with `workspace` attribute `HqFxStudioOff` on vs off."

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `GameConfig_Test.lua` | `hq fx particle budget` | `MaxEmitters * Smoke.Rate * Smoke.LifetimeMax <= MaxParticles`; `LifetimeMin <= LifetimeMax`; `SpeedMin <= SpeedMax`; `Light.Range > 0` and `Light.Brightness > 0`; `MaxLights <= 6` |
| `GameConfig_Test.lua` | `hq fx gate by quality and distance` | `hqFxOn(0, 10)` true; `hqFxOn(3, 10)` false; `hqFxOn(4, 10)` true; `hqFxOn(10, 200)` true; `hqFxOn(10, 200.5)` false |

Expected count: 1313/1313 (baseline 1311 + 2).

## Playtest (Studio, via playtester)
Studio now (world wiring). Smoke run `runPlaytest {mode="smoke"}` plus:
1. Setup: Play, pick a save on a plot; server `StudioTestHook` `setProgression {hqLevel = 4}` for the real player; wait 3 s; camera at the own HQ (≤ 60 studs).
2. Client DM: `Plots.<own>.StarterSalesTent` has `HqArtMode = "Art"`, `HqArtPath` ends `MountainChalet`; its `ChimneySmoke` attachment has an enabled `HqSmoke`, its `WarmLight` attachment an enabled `HqWarmLight` with `Shadows = false`. Report `SavedQualityLevel`; if it is 1-3, both must be disabled instead (then retry at 0 or ≥ 4 if Studio allows).
3. `setProgression {hqLevel = 3}` → after 3 s the same reads on the `AlpineHut` model (old instances gone with the old model).
4. `setProgression {hqLevel = 1}` → `SalesTent`: `HqWarmLight` enabled, no `HqSmoke` anywhere under the model.
5. Distance: move the camera/character > 200 studs from every HQ (e.g. far end of the road) → after 2 s every `HqSmoke`/`HqWarmLight` in `Plots` is disabled (or streamed out).
6. FPS at HQ 4 near the HQ: client mean of `1/dt` over 10 s of `RenderStepped` with `workspace:SetAttribute("HqFxStudioOff", true)` then `false` (set in the client DM); drop ≤ 5 %. Record both numbers.
7. Screenshots at HQ 4 and HQ 3, desktop and phone size (iPhone 7 emulation), smoke visible above the chimney, warm glow in the windows; at night (DayNight) one extra desktop shot.
8. Cleanup: `setProgression {hqLevel = 1}`, `HqFxStudioOff` cleared.

## Acceptance
- `lune run tools/check.luau` PASS, 1313/1313.
- Backlog Accept (a)-(d): smoke at `ChimneySmoke`, warm `PointLight` (no shadows) at `WarmLight`, both within 200 studs and off at quality 1-3, values in `GameConfig.HqFx`; missing attachment does nothing; budget test; Studio steps 1-8 PASS, FPS drop ≤ 5 %, smoke run PASS; MODEL_INTEGRATION bullet written.

## Out of scope
Night-only switching of the HQ light (it stays on day and night), smoke on HQ 1/2 (no chimney in the art), server-side instances, new attachments in the art, a runner step (the effects are client-only).
