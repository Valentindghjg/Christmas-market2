# CM2-NETANIM — Tree visibly goes through the netting machines

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
At the manual machine the player sees a local copy of the carried tree slide through the funnel during the 2 s hold, bare before the middle and netted after it. At the electric machine the sliding `MachineTree` gets its net at mid-cycle.

## Source of truth
Backlog CM2-NETANIM; DECISION_LOG 2026-12-03 R6 (client-side only); MODEL_INTEGRATION "Netting machine art" (`Mouth` (0, 2.9, 1.45), `Exit` (0, 2.9, -1.25); flow +Z to -Z); plans NET1, NET4.

**Why the owner saw no motion (ticket (b), static finding).** `NettingFx` is sound: `CycleStart` (`os.time()`) and `GetServerTimeNow()` are both Unix seconds, `PathIn`/`PathOut` exist on art and primitive, the anchored tree is moved locally. Likely causes, not bugs: (1) the manual machine every player sees (HQ 1) has no animation; the electric one needs HQ 2 and $10,000. (2) `PathIn`/`PathOut` sit on the housing faces (z ±2.4 of 4.8), so only the tree top above the 4.2-stud housing shows. Studio E1 confirms; if the pivot does not move, FAIL and the planner files an L follow-up (this task is not widened).

## Implementer tier
Tier: M. Reason: client state machine (hold, cancel, result wait) plus a behaviour-identical extraction of the server net-look code into a shared module; no save, money, remote or server timing change.

## Skill checks
- `--!strict`, typed signatures, no globals; `NetSlide` and `NetLook` are plain functions; no new framework or signal library.
- Server stays authoritative; copies live only in the client-made `workspace.NettingFxLocal`; no new remote.
- One RenderStepped connection (the existing one); copies are built once per hold, never per frame.
- Streaming: every `FindFirstChild` is nil-checked; a missing machine or attachment cancels cleanly.
- A key hold the MCP cannot drive is BLOCKED, never PASS.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/NetLook.lua` | New | `squeeze`, `applyNetLook` (moved verbatim from NettingWorld), new `addNet` |
| `src/shared/NetSlide.lua` | New | pure slide math and constants |
| `src/server/Services/NettingWorld.lua` | Change | delete the moved helpers; alias to NetLook |
| `src/client/NettingFx.client.lua` | Change | electric net switch; manual slide |
| `tests/studio/Cases/NetSlide_Test.lua` | New | headless tests |
| `docs/MODEL_INTEGRATION.md` | Change | one sentence at the end of the NET4 bullet (step 5) |
| `docs/PROGRESS.md` | Change | entry with evidence |

## Data and config
Constants in `NetSlide` (all PROVISIONAL, no GameConfig change): `NET_AT = 0.5`, `CANCEL_GRACE = 0.15` (seconds), `RESULT_TIMEOUT = 2` (seconds). Hold length = `prompt.HoldDuration`, or `GameConfig.Netting.ManualPushSeconds` when that is ≤ 0. No schema, no save field.

## Steps
1. **`NetLook.lua`**: move from NettingWorld verbatim `NET_COLOR`, `NET_TRANSPARENCY`, `reportedNet`, `isNetPart`, `squeezedSize`, `referencePart`, `settleNet`, `squeeze(model: Model)`, `applyNetLook(model: Model, netted: boolean)` (requires `ArtLibrary`, `LotArt`). Split the tail of `applyNetLook` (from `local choice = LotArt.choose(...TreeNet)`) into local `attachNet(model: Model, foot: Vector3, treeHeight: number, yaw: number)`; `applyNetLook` still computes these before `squeeze` (server look bit-identical). New `NetLook.addNet(model: Model)`: return if a `TreeNet` or `NetOverlay` child exists; else compute them with the same formulas on the current geometry and call `attachNet` (no squeeze, no `Netted`).
2. **`NettingWorld.lua`**: require `NetLook`; delete the moved code; `NettingWorld.squeeze = NetLook.squeeze`, `NettingWorld.applyNetLook = NetLook.applyNetLook`. Keep `NET_COLOR` (primitive `NetRoll`). WorldService unchanged.
3. **`src/shared/NetSlide.lua`**: export the constants and these functions:
   - `holdAlpha(elapsed: number, holdSeconds: number): number`: returns 1 if `holdSeconds <= 0`, else `math.clamp(elapsed / holdSeconds, 0, 1)`.
   - `cycleAlpha(now: number, start: any, seconds: any): number?`: nil unless both are numbers and `seconds > 0`; else `math.clamp((now - start) / seconds, 0, 1)`.
   - `isNetted(alpha: number): boolean`: `alpha >= NET_AT`.
   - `travel(alpha: number, treeLength: number, gap: number): number`: `-treeLength / 2 + alpha * (treeLength + gap)`, the tree centre's distance from `Mouth` along the flow.
4. **`NettingFx.client.lua`**: update the header comment to name CM2-NETANIM.
   - **Electric:** replace the inline alpha with `NetSlide.cycleAlpha(serverNow, start, seconds)`. When it is non-nil, call `moveTree(machine, alpha)`, then `if NetSlide.isNetted(alpha) then NetLook.addNet(tree) end` (after the pivot; skip when the tree is not a Model).
   - **Manual:** one slide at a time, in the local `slide: Slide?`, with fields `token`, `phase` ("holding" or "done"), `startedAt`, `doneAt`, `hold`, `original`, `hidden: {[BasePart]: number}`, `bare`, `netted`, `mouth`, `flow`, `gap`, `length`, `centreOffset`.
     - Connect `ProximityPromptService.PromptButtonHoldBegan`, `.PromptButtonHoldEnded` and `.PromptTriggered`. Act only when `player == Players.LocalPlayer` and `prompt:GetAttribute("PromptKind") == "NetTree"`.
     - **HoldBegan:** if a slide exists, finish it first. `machine = prompt:FindFirstAncestor("NettingMachine")`; `Mouth` and `Exit` through the existing `findAttachment`; `original = LocalPlayer.Character:FindFirstChild("CarriedTree")`. If any is nil, do nothing.
     - `bare = original:Clone()`, named `NetSlideTree`; destroy every `JointInstance` and `WeldConstraint` descendant; every BasePart `Anchored = true`, `CanCollide`/`CanQuery`/`CanTouch` false; parent to `workspace.NettingFxLocal` (created once), then `bare:PivotTo(CFrame.new(mouth.WorldPosition))` (upright). From `bare:GetBoundingBox()`: `length = size.Y`, `centreOffset = bare:GetPivot():ToObjectSpace(box).Position`.
     - `netted = bare:Clone()`, parented, same PivotTo, `NetLook.applyNetLook(netted, true)`, then `netted.Parent = nil`.
     - Then hide `original`: store each BasePart's `Transparency` in `hidden`, set 1. `flow = (exit - mouth).Unit`, `gap = (exit - mouth).Magnitude`, `startedAt = os.clock()`, `phase = "holding"`.
   - **Per frame:** cancel if `original.Parent == nil` while holding. `alpha` = 1 in "done", else `NetSlide.holdAlpha(os.clock() - startedAt, hold)`. Show `bare`; once `isNetted(alpha)`, show `netted` instead (parent it, `bare.Parent = nil`). `rot = CFrame.lookAt(Vector3.zero, flow) * CFrame.Angles(math.rad(90), 0, 0)` (lying, trunk first); `centre = mouth + flow * NetSlide.travel(alpha, length, gap)`; pivot the shown copy to `CFrame.new(centre) * rot * CFrame.new(-centreOffset)`. In "done", finish when the character's `CarriedTree` is another instance with `Netted == true`, or after `RESULT_TIMEOUT` from `doneAt`.
   - **HoldEnded:** keep the token, then `task.delay(CANCEL_GRACE, ...)`: if the same slide is still "holding", cancel.
   - **Triggered:** `phase = "done"`, `doneAt = os.clock()`.
   - **cancel / finish (same function):** destroy `bare` and `netted`; restore each stored Transparency on parts whose `Parent ~= nil`; `slide = nil`.
5. **Docs**: append to the MODEL_INTEGRATION NET4 bullet: "CM2-NETANIM: the client nets `MachineTree` at cycle alpha 0.5 (`NetLook.addNet`) and slides a local copy of the carried tree lying from `Mouth` to `Exit` during the manual hold." PROGRESS: the static finding, checks and Studio results.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `NetSlide_Test.lua` | constants | `NET_AT` 0.5, `CANCEL_GRACE` 0.15, `RESULT_TIMEOUT` 2 |
| | hold alpha | (-1,2)→0; (1,2)→0.5; (3,2)→1; (1,0)→1 |
| | cycle alpha | (102.5,100,5)→0.5; (99,100,5)→0; (106,100,5)→1; ("x",100,5)→nil; (1,100,0)→nil |
| | net switch | 0.49 false; 0.5 true; 1 true |
| | travel | (0,8,3)→-4; (0.5,8,3)→1.5; (1,8,3)→7 |

Expected: lane-2 base count + 5 (`<base+5>/<base+5>`).

## Playtest (Studio, via playtester)
No runner step: these are client visuals. Read the values through the MCP on the client; server reads on the server.
1. **E1 electric** (setup as runner step 94, drop one tree): `MachineTree` pivot distance from `PathIn` at about 0.5 / 2.5 / 4.5 s of the cycle ≈ 0.5 / 2.4 / 4.3 studs (±0.7); no `TreeNet`/`NetOverlay` child before 2.5 s, one after. No movement: FAIL "electric slide broken".
2. **M1 manual success** (carry a bare tree, hold E 2 s; MCP cannot hold a key: BLOCKED): at about 1 s `workspace.NettingFxLocal` has one `NetSlideTree` and every `CarriedTree` BasePart has Transparency 1; at about 1.5 s the copy has `TreeNet`/`NetOverlay`; within 2 s after the trigger the folder is empty and `CarriedTree.Netted == true`, visible.
3. **M2 early release** at about 1 s: within 0.5 s the folder is empty, `CarriedTree.Netted == false`, and the Transparencies equal the values read before the hold.
4. **M3 server:** `workspace:FindFirstChild("NettingFxLocal") == nil` on the server during M1.
5. Phone frame time: RC10 phone check.

## Acceptance
- `lune run tools/check.luau` green, `<base+5>/<base+5>`.
- (a) M1–M3 PASS (key hold BLOCKED → "Studio-Test ausstehend"); (b) E1 PASS, finding in PROGRESS.
- (c) Under `src/server` only the NettingWorld extraction; no remote, Protocol or GameConfig change. NET1 runner steps 88/89 still PASS.

## Out of scope
New art or attachments (Mouth/Exit suffice; no MODEL follow-up); moving the machine (owner rule); cycle, hold timing, `PathIn`/`PathOut`; visuals for other clients; sound.

## Overlap
None with GOALPOP, SHOPART6, PCSETICONS, SHOPSCROLL, LAYOUTCAM. Possible: lane-1 CM2-STAFF2 if it edits `NettingWorld.lua` (second to merge rebases).
