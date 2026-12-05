# Decision log, engineering and planner entries of 2026-12-03 (archived, CM2-SLIM run 20, unchanged and in order; binding)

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

## 2026-12-03 — implementer: CM2-TRAFFIC road traffic (plan docs/plans/CM2-TRAFFIC.md; behaviour OWNER DECIDED 2026-11-28 (d), values PROVISIONAL)
- Cars enter at the west end of the approach road and leave there too (west exit): the road ends at the square, so there is no east exit; north-side cars loop round the village tree first.
- Keep right: eastbound z +5, westbound z -5. Plots 4-6 turn right in from the near lane; plots 1-3 turn left from the far lane across the near lane (Cross grant); every exit backs out onto the near lane.
- Supplier truck start depth 66 -> 58 (off the near lane and every car leg).
- Ambient traffic (4 cars) is server-side, like the customer cars; no client-side traffic.
- Playtests run with traffic off (preflight `trafficEnable false`, Amendment 4); step 101 `TRAFFIC_ROAD` turns it on in `road` mode and checks the off path too. Switch `GameConfig.Traffic.Enabled` (false = the old 2-s drive; the passers-by square loop falls back too).
