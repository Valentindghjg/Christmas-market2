# CM2-WF-HEADLESS step 1: which playtest steps can run headless (spike, 2026-12-05)

Docs-only spike, no code and no Studio calls. Source: `origin/main` at the time of writing
(`tests/studio/Playtest/RunPlaytest.lua` BUILD cm2-47, `Steps/*.lua`, `Support/*.lua`,
`tests/headless/run.luau`, `tests/studio/Cases/`). Target path: `docs/research/2026-12-05_HEADLESS_SPIKE.md`.

## Scope and method
- **113 full-mode steps**: every `addStep` installed by `RunPlaytest.execute` outside soak mode, including 22 LEAK_CHECK and 23 CLEANUP. The IDs were cross-checked against the source (no gaps, no duplicates). The last recorded full run was `steps=111 seconds=2683` (44.7 min) at a854a9ef; 41b and one other step were added after it. The 8 soak-mode steps (`Steps/Soak.lua`) are out of scope: they are real-time by design, so they are class b.
- Each step was classified from its header "Step details" and the helpers it calls (`act`, `snap`, `visit`, `advance`, `rejoin` against `teleport`, `prompt`, `serveCounter`, `npcVisit`, Character, HumanoidRootPart and world-folder reads).
- Important for the mocks: the hook drives **R through `context.handleBusinessAction(player, request)`**, which needs a real `Player` (rate limit and reach checks), while the **shadow S calls `companies:handle` directly**. `visit` is a forced server sale (no walking), `advance` moves the server clock, and `Stock.Place` validates on an (x, z) grid (no raycast).

### Classes
| Class | Meaning |
|---|---|
| a | Pure logic. Runs headless with mocks (target: lune, the existing runner). |
| b | Needs Studio Play: a character, a walking NPC or vehicle, prompts in the world, physics or server frame time. |
| b* | Static world check (instances, attributes, geometry). Needs no physics or client, but does need a DataModel with the built world, so it could run under Open Cloud or studio-cli, not lune. |
| c | Mixed. A headless core (the money, save or rule assertions) plus a thin Studio check (walk, prompt or world mirror). |

Backend column: L = lune; OC = Open Cloud Luau Execution or jest-roblox-cli `studio-cli` (a DataModel, but no physics and no players); S = Studio Play.

Mock codes:
- DS: DataStoreService (UpdateAsync, GetAsync, SetAsync, RemoveAsync, IncrementAsync)
- ODS: OrderedDataStore (GetSortedAsync)
- MS: MemoryStoreService
- MP: MarketplaceService (ProcessReceipt)
- PL: a fake Player (UserId, Name, attributes); PL(pos) also needs a character root position for reach checks
- T: a virtual clock (os.time, os.clock, task.wait, the server clock loops)
- TP: TeleportService
- GS: GroupService
- TX: TextService filter
- AN: AnalyticsService

Seconds are rough per-step estimates for the share calculation; the runner prints no per-step times. Raw total: 4671 s, against 2683 s measured. Shares are given from the raw numbers; the scaling factor is about 0.57.

## Table
| ID | Name | File | Class | Backend | ~s | Reason | Mocks |
|---|---|---|---|---|---|---|---|
| 01 | UNIT_RUNNER | Core | a | L | 30 | Runs tests/studio/Cases; lune already runs the same cases (tests/headless/run.luau) | none (exists) |
| 02a | ACTIVE_SAVE | Core | c | L+S | 5 | Save.Create/Play is slot logic; the play also spawns R's character on the plot | DS, PL |
| 02 | SHADOW_JOIN | Core | a | L | 5 | Fixture: synthetic shadow opens a profile and save, customers paused | DS |
| 03 | PREFLIGHT | Core | c | L+S | 20 | Fixture resets are state calls; NPC leftovers and stray Humanoids are world checks | DS, PL, T |
| 04 | ORDER | Core | a | L | 3 | Supplier.PlaceOrder, cash delta, pending orders, all from the snapshot | DS, PL |
| 05 | DELIVER | Core | a | L | 5 | advanceClock plus the server delivery pass; snapshot only | DS, PL, T |
| 06 | BAY_VIEW | Core | b* | OC | 2 | Only the Receiving Bay_n part attributes (world mirror), no physics | - |
| 07 | PLACE | Core | c | L+OC | 4 | Stock.Place is grid validation (x,z, no raycast); DisplayedTrees count is a world mirror | DS, PL |
| 08 | SALE | Core | c | L+OC | 5 | Forced hook visit: sales, cash, revenue are logic; CustomerCar_/PickupTree_ objects are world | DS, PL, T |
| 09 | CARRY | Core | b | S | 4 | Teleports the character and fires the carry prompt; the tree attaches to the character | - |
| 10 | HANDS_FULL | Core | b | S | 3 | Second carry prompt with a tree in hand; character state | - |
| 11 | RESPAWN | Core | b | S | 8 | LoadCharacter and a new HumanoidRootPart | - |
| 12 | WRONG_CAR | Core | b | S | 4 | Character teleport and load prompt at the wrong car | - |
| 13 | LOAD | Core | c | L+S | 5 | Reputation by stars is logic; the load is a prompt at the car with the character | DS, PL(pos), T |
| 14 | ISOLATION_CARRY | Core | c | L+S | 6 | Cross-plot refusal is a server rule; it is reached through teleport and prompt | DS, PL(pos) |
| 15 | ISOLATION_LOAD | Core | c | L+S | 5 | As 14 for the load on the other plot | DS, PL(pos) |
| 16 | EXPIRY | Core | c | L+OC | 10 | Expiry and missedPickups are clock logic; plotClean checks removed objects | DS, PL, T |
| 17 | LOT_WORKER | Core | b | S | 50 | The visible Lot Worker walks the order to the car (pathing, up to 45 s) | - |
| 18 | SELL_BACK | Core | a | L | 5 | Supplier.SellBack refund and replay DuplicateRequest | DS, PL |
| 19 | REJOIN | Core | c | L+OC | 8 | Save round trip and snapshot equality are logic; DisplayedTrees after reload is world | DS, PL |
| 20 | SOAK_FAST | Core | c | L+S | 200 | 6 cycles: the expiry half is clock logic, the worker half is a walking Lot Worker | DS, T |
| 21 | ART_ASSETS | Core | b* | OC | 10 | ArtAssets tree scan; the mesh preload needs ContentProvider | - |
| 24 | SAVE_CREATE | Saves | a | L | 6 | Save.Create, replayed request ID deduplicated | DS, PL |
| 25 | SAVE_SWITCH | Saves | a | L | 10 | Switch saves on the same plot, saves isolated; slot and plot assignment logic | DS, PL |
| 26 | SAVE_RENAME | Saves | a | L | 3 | Save.Rename | DS, PL, TX |
| 27 | SAVE_DELETE | Saves | a | L | 4 | Typed-name confirmation, active save refused | DS, PL |
| 28 | FAIL_CLOSED | Saves | a | L | 8 | Stolen session lock -> SessionLocked, orders refused (pattern of PersistenceService_Test) | DS, PL |
| 29 | COOP_JOIN | Saves | a | L | 12 | Co-op create, shadow joins by code, shared plot | DS, MS, PL |
| 30 | COOP_SHARED_CASH | Saves | a | L | 8 | One cash balance for two members; one request ID debits once | DS, PL |
| 31 | COOP_RULES | Saves | a | L | 12 | OwnerOnly, seat limit, old code dead, resizing | DS, MS, PL |
| 32 | COOP_REMOVE | Saves | a | L | 15 | Removed member loses access, rejoins, plays while owner away | DS, MS, PL |
| 33 | LOCATOR_CLAIM | Saves | a | L | 4 | Save-to-server map entry for job "studio", renewal | DS, MS, T |
| 34 | ELSEWHERE | Saves | a | L | 15 | Foreign map entry plus stolen lock -> SaveInUseElsewhere, TeleportUnavailable | DS, MS, TP, PL |
| 35 | FINDER | Saves | a | L | 25 | Teammate finder listings, ListingGone, relist and stop | DS, MS, PL |
| 82 | SAVE_SUMMARY | Saves | a | L | 45 | Profile summary written within 40 s (async writer) | DS, PL, T |
| 36 | ROW_FILL | RowFill | a | L | 25 | Row placement rules OutsideLot/KeepClear/TooClose, replay, store back; 10-s rate waits | DS, PL, T |
| 37 | NPC_WALK | Npc | b | S | 140 | Walking customers, 10 states, 0 snaps, car swap (known flake) | - |
| 38 | NPC_GIVE_UP | Npc | b | S | 110 | Browse and walk-out timing with real pathing | - |
| 39 | NPC_REJOIN_CLEANUP | Npc | b | S | 30 | A rejoin removes the live customer, car and Humanoid | - |
| 40 | NPC_REAL_ARRIVAL | Npc | b | S | 60 | Unpaused live arrival walks the 10 states; player loads | - |
| 78 | NPC_ONE_SPACE | Npc | c | L+S | 70 | Parking hold (npcSnapshot held) is simulation logic; the cars and walk are live | DS, T |
| 83 | NPC_BROWSE | Npc | b | S | 100 | Browse stops within ArriveRadius, no snapped look | - |
| 84 | NPC_BROWSE_PERF | Npc | b | S | 60 | 24 load NPCs, server frame time <= 16 ms | - |
| 41 | CHECKOUT_MANUAL | Checkout | b | S | 120 | Queue slots, root distances, prompt in the same frame | - |
| 41b | CHECKOUT_CARRY | Checkout | b | S | 90 | Served sale lands in R's hands; counter spot positions | - |
| 42 | REVIEW_SIGN | Reviews | c | L+OC | 30 | Reviews window, ratingTenths, rejoin are logic; sign parts, fence gap and sign text are world | DS, PL, T, TX |
| 43 | LOT_LIKE | Reviews | c | L+S | 8 | Like, AlreadyLikedToday, OwnLot are logic; OutOfReach needs the character position | DS, PL(pos), T |
| 44 | STAFF_CASHIER | Staff | b | S | 90 | Cashier NPC on duty at its point serves walking customers | - |
| 45 | STAFF_BREAK | Staff | b | S | 110 | Cashier walks to the rest seat and back | - |
| 46 | STAFF_LOT_WORKER | Staff | b | S | 120 | Lot Worker loads and restocks by walking | - |
| 46a | STAFF_TWO_LOT_WORKERS | Staff | c | L+S | 200 | Hire, DuplicateRequest, AlreadyHired, cash are logic; two walking workers are live | DS |
| 47 | STAFF_SAVE_CLEAN | Staff | c | L+OC | 8 | staffEnergy and breakArea save values are logic; Staff_* models removed is world | DS |
| 48 | EMPLOYEES_TAB | Staff | a | L | 3 | Server-side summary staff rows, costs, capacity, locked | DS, PL |
| 49 | BREAK_AREA_MOVE | Staff | c | L+S | 40 | MoveBreakArea validation (KeepClear, OutsideLot, TooClose) is logic; Cashier rests at the new seat | DS |
| 50 | BREAK_AREA_MODE | Staff | c | L+OC | 10 | Move and back through the action is logic; plot follows is world | DS, PL |
| 51 | SHOP_RECEIPT | Shop | a | L | 10 | ProcessReceipt grant, idempotent replay, ledger, rejoin | DS, MP, PL |
| 52 | SHOP_PERKS | Shop | c | L+S | 20 | CashX2, pass and instant delivery are logic; Cashier energy needs the live staff NPC | DS, MP, PL, T |
| 53 | SHOP_GUARD | Shop | a | L | 5 | Catalog states, ComingSoon, UnknownProduct, NotProcessedYet, no prompts | DS, MP, PL |
| 102 | VIP_GUEST | Shop | c | L+S | 180 | Grant idempotency and 10x payout are logic; VIP avatar, prompt and 92-s walk-out are live | DS, MP, T |
| 54 | TUTORIAL_FLOW | Tutorial | c | L+S | 60 | Server-owned tutorial steps are logic; checkout via teleport, prompt and npcVisit | DS, PL |
| 55 | TUTORIAL_FRESH | Tutorial | a | L | 15 | New saves start with 3 starter trees, tutorialOffered | DS, PL |
| 80 | FUNNEL_FLOW | Funnel | c | L+S | 60 | Funnel log entries are logic; the first sale uses serveCounter with a walking customer | DS, PL, AN |
| 85 | ONB3_FIRST_CUSTOMER | Onboarding | b | S | 70 | A live customer waits for stock, walks to the counter (15-s wait) | - |
| 81 | JOIN_FLOW | StartFlow | c | L+S | 30 | Save.Hold PlotTaken and the funnel are logic; spawn at EntranceSpawn and death respawn are character | DS, PL, AN |
| 56 | MAP_WORLD | Map | b | S | 30 | Map instance plan plus server frame work <= 16 ms (needs the live server) | - |
| 57 | MAP_RESERVE | Map | b* | OC | 20 | Reserve rows through every lot level; instance geometry | - |
| 69 | SURFACE_GAPS | Map | b* | OC | 10 | Surface geometry gaps, Baseplate absent | - |
| 58 | PROGRESSION_LADDER | Progression | c | L+OC | 25 | Costs, NotNextLevel, replay are logic; bay lines and CarPark visuals are world | DS |
| 59 | HQ_FOOTPRINTS | Progression | b* | OC | 20 | HQ 1-4 model clearances and fence per level; instance geometry | - |
| 79 | PARKING_MIGRATION | Progression | c | L+OC | 20 | Schema 23 migration and tier are logic; Parking_ models count is world | DS |
| 97 | APPEAL_STATS | Progression | c | L+S | 70 | Appeal, cap and salesStats are logic; the served customer is live (35-s wait) | DS, PL, T |
| 60 | DAY_CYCLE | DayNight | a | L | 15 | Day clock, night arrival rate, DaySyncAt, summary, saved day after rejoin | DS, PL, T |
| 61 | NIGHT_LIGHTS | DayNight | b* | OC | 5 | Counts tagged lights in the world | - |
| 62 | LEADERBOARD_FLUSH | Leaderboards | a | L | 25 | Ordered-store writes vs save and ledger, rate limit, published rows | DS, ODS, PL, T |
| 63 | LEADERBOARD_BOARDS | Leaderboards | b* | OC | 5 | Four boards on the square, Screen parts | - |
| 63b | VILLAGE_BOARD | Leaderboards | c | L+OC | 10 | Published village rows are logic; Board_Village Screen and Level labels are world | DS, ODS |
| 64 | TREE_ART | Trees | b* | OC | 30 | 50 trees per kind: art mode, size, ground contact, label height | - |
| 65 | PLOT_PICK | PlotPicker | a | L | 15 | Save.Plots list, PlotTaken, InvalidPlotId, plot reassignment | DS, PL |
| 66 | LOT_ART | LotArt | b* | OC | 15 | HQ, counter, bays, fences, gate art at lot-frame positions | - |
| 73 | VEHICLE_ART | Vehicles | b | S | 60 | Truck and cars move, roof tree welded and moves with the car | - |
| 101 | TRAFFIC_ROAD | Vehicles | b | S | 60 | Road traffic arrival timing | - |
| 103 | BUS_ROUTE | Vehicles | b | S | 120 | Bus alight, sale and board with walking passengers | - |
| 67 | DAILY_REWARD | Quests | a | L | 20 | Streak, reset, group bonus, claim window, rejoin | DS, GS, PL, T |
| 68 | QUEST_BOARD | Quests | a | L | 20 | Board rotation, bonus lock, claims, replay, rejoin | DS, PL, T |
| 70 | SUPPLIER_CART | Supplier | a | L | 20 | Cart order cost 133, replay, UnexpectedField, sell-back refund | DS |
| 99 | HQ_SPECIES | Supplier | c | L+OC | 20 | SpeciesLocked, HQ 2 pricing, cost 90 are logic; the placed BalsamFir art and label are world | DS |
| 71 | ADVENT_CALENDAR | Advent | a | L | 25 | Door rules, rewards, mask, rejoin, fresh save (adventNow override) | DS, PL, T |
| 72 | EVENT_SHOP | Events | a | L | 20 | Event clock, Event.Buy, limits, UnexpectedField, rejoin | DS, PL, T |
| 72b | ADVENT2_SHOP | Events | a | L | 30 | As 72 for Advent2; 11-s rate wait first | DS, PL, T |
| 72c | ADVENT3_SHOP | Events | a | L | 30 | As 72 for Advent3; 11-s rate wait first | DS, PL, T |
| 72d | ADVENT4_SHOP | Events | a | L | 30 | As 72 for Advent4; 11-s rate wait first | DS, PL, T |
| 91 | DECOR_SHOP | Decor | a | L | 15 | Decor.Buy gate, prices, crate, replay, rejoin | DS, PL |
| 92 | DECOR_PLACE | DecorPlace | c | L+OC | 15 | Decor.Place grid rules, crate counts, replay, rejoin are logic; model art, collider, prompt, yaw are world | DS, PL |
| 92b | DECOR_LOOK | DecorPlace | b | S | 90 | 25 decor models placed and held 60 s for screenshots | - |
| 92c | LAYOUT_MOVE | DecorPlace | c | L+OC | 20 | Decor.Move rules and persistence are logic; moved model is world | DS, PL |
| 86 | STORM_SALE | Storm | a | L | 20 | Storm multiplier on forced sales (stormNow override) | DS, PL, T |
| 88 | NET_FLOW | Netting | c | L+S | 40 | NotNetted, MachineBusy, HoldRequired, netted flag are logic; OutOfReach, hold prompt, net overlay width are live | DS, PL(pos) |
| 89 | NET_REJOIN | Netting | c | L+OC | 20 | Netted flag survives rejoin (logic); PickupTree Netted attribute is world | DS, PL |
| 93 | NET_NETTER | Netting | b | S | 150 | Netter NPC nets and Lot Worker loads by walking | - |
| 94 | NET_ELECTRIC | Netting | c | L+S | 120 | Electric machine purchase once is logic; drop, netting and bonus load are live | DS, PL |
| 94b | NET_SELF | Netting | b | S | 200 | Player nets at the machine, Netter and rack flow | - |
| 98 | LOT_MANAGER | LotManager | b | S | 180 | Lot Manager walks to the HQ computer, collision and feet checks (order logic is in LotManagerJob_Test) | - |
| 95 | PEDS_TEMPLATES | Passersby | b* | OC | 3 | Template models and part flags; static | - |
| 96 | COCOA_MACHINE | Cocoa | c | L+S | 120 | Cocoa.Buy, AlreadyOwned, +25 are logic; drinking customer at CupSpot is live | DS, PL, T |
| 100 | DECOR_SIGHTSEERS | Sightseers | c | L+S | 120 | Appeal percent and tip amount are logic; the sightseer walk is live | DS, PL, T |
| 87 | WELCOME_GIFT | WelcomeGift | a | L | 30 | Window bounds, once guard, AlreadyGranted, NotEligible, rejoin | DS, PL, T |
| 90 | GOAL_LADDER | Goals | c | L+S | 150 | Goal.Claim, GoalNotReady, GoalStale, replay are logic; two counter sales with live customers | DS, PL, T |
| 74 | EXPLOIT_FORGED | Exploit | a | L | 30 | Forged payloads into the real handlers; all ok == false | DS, MP, PL |
| 75 | EXPLOIT_CROSS | Exploit | c | L+S | 15 | Cross-save refusals are logic; S's checkout prompt trigger needs teleport | DS, PL(pos) |
| 76 | EXPLOIT_REPLAY | Exploit | a | L | 10 | Concurrent receipts and request IDs grant once | DS, MP, PL |
| 77 | EXPLOIT_FLOOD | Exploit | a | L | 80 | Rate limits hit, then answer again after a 61-s real wait | DS, MP, PL, T |
| 22 | LEAK_CHECK | Runner | b | S | 20 | Live NPC leftovers and paused-customer state | - |
| 23 | CLEANUP | Runner | c | L+S | 15 | Restore fixtures; world part removes NPCs | DS |

## Summary
| Class | Steps | Est. raw s | Share of run time | Scaled min (of 44.7) |
|---|---|---|---|---|
| a | 40 | 708 | 15 % | ~6.8 |
| c | 37 | 1764 | 38 % | ~16.9 (the core moves; the slow live part stays) |
| b | 26 | 2079 | 45 % | ~19.9 |
| b* | 10 | 120 | 3 % | ~1.1 |

- **(a) covers about 15 % of full-run time (about 7 min of 45)**. The research doc assumed about 60 min of pure logic, but that does not hold: the time is in walking customers, staff, vehicles and their poll windows (b, and the live half of c).
- Splitting the c steps moves their money, save and rule assertions headless but saves little Studio time, because their thin check is the slow part (walks of 40-200 s). Realistic full-run saving: **7-9 min** (a plus b* on OC). The full run would go from about 45 to about 36-38 min.
- **The bigger win is frequency, not minutes.** The 40 a-steps (saves, co-op, receipts, exploits, events, quests, rate limits) would run in `lune run tools/check.luau` on every task, instead of every fifth task in the Studio batch.
- A virtual clock also removes real waits that only exist to clear rate windows: 77 (61 s), 72b-d (3 × 11 s), 36 and the ensureDouglas helper in `Npc.lua` (10 s each), 82 (up to 40 s of polling) and every `RateLimited` 61-s retry in `saveActAs`.
- Smoke run (13 steps): 02 and 04-05 are a; 02a, 03, 07, 08, 13, 19 and 23 are c; 09, 41 and 22 are b. The smoke run must stay in Studio, but its money and save half could be checked headless first.

Mock demand (steps needing each mock, a / c):

| Mock | a | c |
|---|---|---|
| DS | 39 | 37 |
| PL | 36 | 26 (6 of them PL(pos)) |
| T | 16 | 14 |
| MS | 6 | 0 |
| MP | 5 | 2 |
| ODS | 1 | 1 |
| TP, GS | 1 each | 0 |
| TX | 1 | 1 |
| AN | 0 | 2 |

## Top 10 steps by value to move headless
Value = risk area (money, saves, security) × time saved × ease (an existing Case pattern).

| # | Step(s) | Why |
|---|---|---|
| 1 | 77 EXPLOIT_FLOOD | Remote rate limits; 61 s of real wait goes to 0 with T; security-critical |
| 2 | 76 EXPLOIT_REPLAY | Concurrent receipts and request IDs grant once; money idempotency |
| 3 | 28 FAIL_CLOSED | Session-lock loss fails closed; DS fake already proven in `PersistenceService_Test` |
| 4 | 30 COOP_SHARED_CASH (+29, 31, 32) | Shared cash debits once; co-op rules; DS + MS |
| 5 | 51 SHOP_RECEIPT (+53) | ProcessReceipt grant, ledger, replay, unknown user; MP fake exists in `MonetizationService_Test` |
| 6 | 82 SAVE_SUMMARY | Async summary writer; up to 40 s of polling goes to 0 with T |
| 7 | 35 FINDER (+33, 34) | Cross-server listings and locator; the most save steps per Studio minute |
| 8 | 74 EXPLOIT_FORGED | Every action with forged payloads; pure protocol validation |
| 9 | 72b / 72c / 72d (+72, 71) | Event and advent money with idempotency; 33 s of rate waits; the calendar is already a time override |
| 10 | 67 DAILY_REWARD + 68 QUEST_BOARD | Streak and rotation money; T removes the UTC-midnight or 4-h boundary re-run flake |

## What `tests/studio/Cases` shows, and what is missing
Pattern that already works:
- `tests/headless/run.luau` (lune) loads `src/` modules through a fake `game:GetService` tree and runs every `*_Test.lua` case.
- The services take their dependencies as arguments: for example `PersistenceService.new(store, jobId, clock)` and `CompanyStateService.new(persistence, clock)`.
- 17 cases build an in-memory `fakeStore()` (UpdateAsync with the key-length rule). `MonetizationService_Test` fakes receipts, `LotManagerJob_Test` injects a clock, and `Playtest_Test` already loads `RunPlaytest.lua` headless for its pure helpers.
- Logic modules use no Roblox datatypes. `Vector3`, `CFrame` and `Instance.new` appear only in the `*World`, `NpcAvatar` and `StaffNpcWorld` modules and in `StudioTestService`, so a logic-only boot is feasible.

Missing for step 2:
1. **A composition root.** The steps talk to `StudioTestHook`, which is wired in the 70 KB script `src/server/main.server.lua` (context, companies, saveSlots, world services). Headless needs that wiring as a module, with the world services stubbed. This is the largest code change in step 2.
2. **A shared mock kit.** `fakeStore` is copy-pasted in 17 cases. Nothing exists yet for OrderedDataStore, MemoryStoreService (queue and sorted map), TeleportService, GroupService, TextService or a real ProcessReceipt loop. The runner's `DataStoreService` is an empty table, and any other service raises "headless runner does not expose".
3. **A fake Player.** The runner's `Players:GetPlayerByUserId` returns nil, so `act` for R fails with `NoPlayer`. Two options:
   - a Player double (UserId, Get/SetAttribute, a Character with a HumanoidRootPart position for the 6 PL(pos) steps);
   - running the a-steps as synthetic users, which bypasses the real remote path (rate limit, reach) and loses what 74-77 test.
4. **A virtual clock.** `poll` and the step timeouts use `os.clock`, and steps call `task.wait(11/15/35/61)`; server loops (delivery pass, summary writer, autosave) run on real time. This needs a scheduler that the hook's `advanceClock` and `poll` both drive.
5. **A step adapter.** Steps are closures over `ctx` (from `Support/Base.lua`, which reads Workspace plot folders). A headless `ctx` must supply the same API, with the world helpers (`plotFolder`, `displayedCount`, `hasObject`) either absent (and a step that needs them fails loudly) or split out into the Studio half.
6. **Output.** Print FAIL lines plus one summary line, as `check.luau` already does.

## Risks
- **Fidelity:** a mock DataStore hides the real UpdateAsync retries, throttling and budget, the 4 MB limit and `_Studio` store naming; a mock receipt loop hides Roblox's retry semantics. The Studio full run must keep at least one save and one receipt step (19 and 51) as a canary.
- **Coverage drift:** each c step becomes two tests (headless core plus Studio thin check) that must stay in sync. The step 1 table must be updated whenever a step changes.
- **The real-remote path:** if R becomes synthetic, 74-77 stop testing the Player-keyed rate limit and the reach checks. A Player double is needed for those.
- **Order dependencies:** the needs chains (03 → 04 → 05 ...) rely on the fixture state of 02a, 02 and 03, which include world work. The headless shard needs its own fixtures.
- **Backend limits:**
  - lune has no Instance or datatypes, so b* steps need OC.
  - OC caps a task at 5 min, 10 open tasks and 5 starts per minute, and needs a private test place, an API key, and an owner ruling on whether uploading to a private place counts as publication (research open point 6).
  - `studio-cli` runs serially and needs the Jest format, or an adapter.
- **False confidence:** the snap flake (37), the queue geometry (41) and the perf gates (56, 84) are where real failures occurred. They stay in Studio, so the full run is still required at milestones.

## Recommendation for step 2
Start with lune. It extends the existing runner, needs no key, place or owner decision, and fits `check.luau`.
1. Add a mock kit (DS, ODS, MS, MP, T, PL).
2. Extract the composition root.
3. Add a headless `ctx` with the same helper names.
4. Port the Top 10 first, then the remaining a-steps.
5. Mark the moved steps `headless` in `RunPlaytest` so the full run skips them (the full run then runs b, b* and the thin half of c).

OC or studio-cli then becomes an optional second phase for the 10 b* steps, which save only about 1 min.
