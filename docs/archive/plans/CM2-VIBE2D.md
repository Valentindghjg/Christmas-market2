# CM2-VIBE2D — Gap strips as a forest edge, not a hedge row

Planner Opus 5.5 · implementer-high · playtester · reviewer · `cm2-task`.
Rule: all decided; anything missing, the implementer stops and reports.

## Goal
The four strips between lots show 6 scattered firs of very different size with open snow, bushes, tufts, a stump and a rock between them, tall firs toward the back wall. Every other VIBE2C piece stays put.

## Source of truth
Owner 2026-11-29 after `95ef71d`: "zwischen dem linken und dem rechten Hub eine komplett gerade Reihe von Bäumen, die ganz nah aneinander ineinander sind … Das sieht scheiße aus"; outer forest is fine. Live Studio (coordinator): GapFir_16..30 at x -50.1..-50.7, |z| 58.5..145.5, steps 5.2-8.1, scale 1.60-1.70.
**Why VIBE2B/2C failed:** usable x is only **-58..-43 (W) and 52..67 (E)**, 15 studs (lot boxes end at -61 / -40 and 49 / 70, minus 3 keep-out). Firs at scale 1.6-1.7 have crown radius 7.0-7.4: lateral room ±0.5 at most, and 15 at 6.2 pitch overlap ~8 studs each; pitch changes cannot fix count and scale. The side sight rule for strips 2 and 3 forced that closed screen; it is dropped there (view onto the neighbour lot; owner wants gaps), strips x -194..-153 and 162..191 keep it. Back sight, keep-outs, lot clearance, hide rules unchanged. Values PROVISIONAL. Verified on a scratch copy: headless 923/923, stylua, selene clean.

## Implementer tier
Tier: M. Reason: seeded world generation with retry placement; no save, money, inventory or remote change.

## Skill checks
- (luau-core) Deterministic: main stream order unchanged; strips draw only from their own stream (`GAP_SEED`) in the code order below; arrays, no `pairs`.
- (building) No new art: fill uses existing `LotArt.GREENERY_ART` art (BushA included) and `RockCluster`; `MapWorld` unchanged.
- (lighting/performance) Forest, Greenery keep `CastShadow` false; world under the caps.
- (building/collaboration) Evidence: step 56 overlaps 0, step 57 PASS, screenshots in PROGRESS; low-risk, no owner gate.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/MapLayout.lua` | Change | config, `gapStripIssues`, gap block |
| `tests/studio/Cases/MapLayout_Test.lua` | Change | tests below |
| `docs/MODEL_INTEGRATION.md` | Change | step 4 |
| `docs/PROGRESS.md` | Change | entry, evidence, screenshots |

## Data and config (MapLayout)
Crown radius r = `GAP_CROWN` 4.375 × scale (half of ForestFir w 8.75): scale 0.75 → 3.28, 1.0 → 4.38, 1.3 → 5.69, 1.5 → 6.56, 1.7 → 7.44. Min open ground between crowns `GAP_CROWN_GAP` 2.0. Lateral room 7.5 − r: 0.75 → ±4.2, 1.0 → ±3.1, 1.7 → ±0.06.

| Key (after `HIDE_CLEARANCE`; remove `GAP_FIRS`) | Value |
|---|---|
| `MapLayout.GAP_SEED` | 2911 |
| `MapLayout.GAP_CROWN`, `GAP_CROWN_GAP` | 4.375, 2.0 |
| `MapLayout.GAP_LATERAL_SD`, `GAP_BEND`, `GAP_STEP_SPREAD` | 1.5, 1.0, 6 |
| `MapLayout.GAP_MAX_TREES`, `GAP_SCALE_SPREAD`, `GAP_TALL_SCALE`, `GAP_MAX_TALL` | 6, 0.6, 1.45, 2 |
| local `GAP_LEGACY_DRAWS` | 236 (4 × 59 old gap draws, burnt from the main stream) |
| local `GAP_HALF, GAP_NEAR, GAP_FAR` | 7.5, 51, 153 |
| local `GAP_TREES` (largest first: lo, hi, min \|z\|) | {1.55,1.70,100}, {1.45,1.62,90}, {1.10,1.35,0}, {1.05,1.30,0}, {0.75,1.00,0}, {0.75,1.00,0} |
| local `GAP_FILL_SPACING, GAP_TUFT_REACH, GAP_LOT_GREEN_CLEAR` | 0.3, 3, 1.0 |
| local `GAP_FILL` (art, scale, near) in order | BUSH_A 0.9-1.3 · BUSH_B 0.9-1.3 · BUSH_C 0.9-1.3 · STUMP 0.9-1.1 · ROCK 0.55-0.8 · TUFT_A, TUFT_B, TUFT_A, TUFT_B 0.9-1.3 `near = true` |
| new local `BUSH_A` | `"Environment/BushA"`; `ART[BUSH_A] = LotArt.GREENERY_ART[BUSH_A]` |
| `COUNTS` | FIR 122 → 86, ROCK 24 → 28, BUSH_B 8 → 12, BUSH_C 8 → 12, TUFT_A 16 → 24, TUFT_B 16 → 24, STUMP 4 → 8, new BUSH_A 4 |

Result (verified): per strip 6 firs (`GapFir_01..24`) + 9 fill (`GapGreen_01..36`, group `Greenery`). Map **586 / 274,160 / 1,852**; world **682 / 289,400 / 2,020** (was 682 / 291,160 / 2,052).

## Steps
1. New `export type GapTree = { x: number, z: number, scale: number }` and pure `MapLayout.gapStripIssues(trees: { GapTree }): { string }` (before `local function overlaps`). Sort a clone by |z|; append codes in this order: `"count"` if # > GAP_MAX_TREES; `"crowns"` if any pair's distance (x, \|z\|) < GAP_CROWN·(sa+sb) + GAP_CROWN_GAP; `"scales"` if max−min scale < GAP_SCALE_SPREAD; `"tall"` if more than GAP_MAX_TALL have scale ≥ GAP_TALL_SCALE; `"lateral"` if population SD of x < GAP_LATERAL_SD; `"bend"` (once) if for any consecutive triple a,b,c the distance of b from line a–c (in x, \|z\|) < GAP_BEND; `"rhythm"` if max−min of consecutive \|z\| steps < GAP_STEP_SPREAD.
2. Replace the whole "Plot gaps (CM2-VIBE2C)" block of `generate()` with the block below (strips list unchanged, W_N, W_S, E_N, E_S).
```lua
for _ = 1, GAP_LEGACY_DRAWS do nextRandom() end
local gapState = MapLayout.GAP_SEED
local function gapRand(lo: number, hi: number): number
	gapState = (gapState * 16807) % 2147483647
	return lo + (hi - lo) * gapState / 2147483647
end
-- lotGreen = LotArt.GREENERY world boxes, all plots (as test lotGreeneryBoxes); gapIndex, greenIndex = 0, 0
for _, strip in strips do
	local trees = {}
	for attempt = 1, 200 do
		trees = {}; local ok = true
		for _, class in GAP_TREES do
			local done = false
			for _ = 1, 200 do
				local s = gapRand(class[1], class[2])
				local yaw = YAWS[math.min(4, math.floor(gapRand(0, 4)) + 1)]
				local hx, hz = halfExtents(FIR, s, yaw)
				local r = MapLayout.GAP_CROWN * s
				local x = strip.x + gapRand(-(GAP_HALF - hx), GAP_HALF - hx)
				local t = gapRand(math.max(GAP_NEAR + hz, class[3]), GAP_FAR - hz)
				-- clear: for every o in trees, sqrt((x-o.x)^2+(t-o.t)^2) >= r + o.r + GAP_CROWN_GAP
				if clear then insert {s, yaw, x, t, r}; done = true; break end
			end
			if not done then ok = false; break end
		end
		if ok then ok = #MapLayout.gapStripIssues(<trees as {x, z = t, scale = s}>) == 0 end
		if ok then break end
		assert(attempt < 200, "MapLayout: gap strip")
	end
	-- per tree in order: near("GapFir_%02d", FIR, "Forest", x, sign*t, s, yaw); footprint into treeBoxes
	for _, entry in GAP_FILL do
		greenIndex += 1 -- id "GapGreen_%02d"
		for _ = 1, 400 do
			local s = gapRand(entry.scale[1], entry.scale[2])
			local yaw = gapRand(0, 360)
			local hx, hz = halfExtents(entry.art, s, yaw)
			local x = strip.x + gapRand(-(GAP_HALF - hx), GAP_HALF - hx)
			local t = gapRand(GAP_NEAR + hz, GAP_FAR - hz)
			-- piece = fixed(id, entry.art, "Greenery", x, 0, strip.sign * t, yaw); piece.scale = s
			-- clear: box distance >= FIXED_CLEARANCE to treeBoxes, >= GAP_LOT_GREEN_CLEAR to lotGreen, >= GAP_FILL_SPACING
			-- to this strip's fills; near: <= GAP_TUFT_REACH to one non-near fill. Accept: generated, boxes, fills (+anchors)
		end
		-- none accepted after 400: error("MapLayout: cannot place " .. id)
	end
end
```
   No other draws in the block.
3. Test header comment: append "CM2-VIBE2D: 60 gap firs -> 24 firs + 36 fill (map 586 / 274160 / 1852; world 682 / 289400 / 2020)".
4. MODEL_INTEGRATION "Forest wall (CM2-VIBE2)": rewrite the GapFir part of bullet 4 (usable x, radii, classes, fill, own stream), sight-line bullet (sides = x -194..-153 and 162..191; inner strips follow `gapStripIssues`), counts FIR 86 / Rock 28 and totals; CM2-10W budget line "586 / 274160 / 1852 since CM2-VIBE2D".
5. Any failing test or assert: stop and report; do not retune.

## Tests (headless)
| Test | Change |
|---|---|
| VIBE2B "reserve, gaps and back wall…" | drop `strips`, its `GapFir_` branch and loop |
| VIBE2C "the whole forest…" | strip index `/ 15` → `/ 6` |
| "places the contract counts within the map budget" | 1852 / 586 / 274160 |
| "keeps forest pieces inside their zones and apart" | `#forest = 84 + 96 + 24 + 23 + 10 + 10 + 8`; `#near = 96 + 24 + 23 + 10 + 10 + 8` |
| "near trees are tall…" | height check skips `^GapFir_` |
| "no view through the plot sides" | `strips = { {-194,-153}, {162,191} }`; building branch on `stripIndex == 2` |
| "plan falls back or skips missing art …" | fallback 18, missing 38, partialMissing 37 |
| "places the 52 roadside greenery pieces" | count only ids `^Green_` |
| "world budget with lot greenery" | 289400 / 2020 / 682 |
| new "gap strips read as a forest edge, not a row (CM2-VIBE2D)" before the budget test | below |

New test, per strip k = ceil(n/6) for GapFir, ceil(n/9) for GapGreen: 6 firs; `#gapStripIssues == 0`; the two largest scales stand at \|z\| ≥ 90; fill arts in order BushA, BushB, BushC, Stump, RockCluster, GrassTuftA, GrassTuftB, GrassTuftA, GrassTuftB, group `Greenery`, each footprint inside a `GAP_ZONES` box; `sightGap` of fir intervals (CANOPY intervals) over 53..150 ≥ 6 (real open gaps); with fill footprints added ≤ 12 (no bare stretch). Fixture of the rejected VIBE2C row (i = 0..14: x = -50.5 ± 0.3 alternating, z = -(58.5 + 87i/14), scale 1.60 + 0.1i/14) must return all of count, crowns, scales, tall, lateral, bend, rhythm.
Measured: crown gap 2.09-3.81; scales 0.76-1.70 (heights 12-27); tall pair \|z\| 92-145; fir-only open 10.1-15.2; with fill 4.6-10.2.
Other tests unchanged and passing.

## Playtest (Studio, via playtester; now: world wiring)
1. (Owner in Play: wait for Edit mode.) Smoke run; step 56 PASS (overlaps 0, pieces = plan count), step 57 PASS.
2. Screenshots in PROGRESS: (a) camera (-85, 38, -45) looking at (-150, 8, -150); (a2) (-95, 38, -45) looking at (-50, 6, -110); (b) from the road (-20, 6, -5) looking at (-55, 8, -100); (c) down a strip (-50.5, 12, -40) looking at (-50.5, 6, -150), and (59.5, 12, -40) at (59.5, 6, -150). Expected: 6 separate firs per strip, snow between every crown, clearly mixed heights, fill between, no line; tall firs at the back.

## Acceptance
- `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` 923 run, 923 passed (922 + 1), `rojo build`.
- Counts and budgets as above; non-gap pieces identical to VIBE2C; owner look check.

## Out of scope
New art, outer walls, zones, reserve, lot greenery, caps, backlog/DECISION_LOG (reviewer).
