# CM2-SHOPAPPEAL: making the Robux products wanted (design, base chat 2026-12-05)

Owner request (2026-12-05 ~15:30, verbatim): „die letzte aufgabe die ich noch machen wurde ist das wir die robux sachen schmackhafter machen muss das leute die auch wirklich wollen und kaufen“, then „ich will das du das noch besser ausarbeitest also den plan von oben ich will das du ihn perfekt machst“.
Status: design by the base chat (cm2-plan). The owner approved all three points of section 6 (2026-12-05 ~15:45, verbatim: „ja, alle drei punkte ok“), so they are OWNER DECIDED. Planner-high turns it into backlog rows and plans `docs/plans/CM2-SHOPAPPEAL-a/-b/-c.md`.

## 1. Diagnosis (what exists, what is missing)
The game already has:
- a shop with tabs, "Best value" badges and the "+N% bonus" line on cash packs (`shopBadgeBestValue`, `shopPerkCashBonus`);
- one rotating offer pop-up every 5 minutes for 20 s (CM2-OFFERPOP, owner 2026-11-30), with no pressure wording, skipped in the tutorial and while a window is open;
- the VIP guest prompt at the guest (CM2-VIP);
- a thanks notice after a purchase (`MonetizationService`);
- "+X% customers" on decor cards (DECORECON);
- 24 products with IDs (9 premium decor, 2 special trees, 3 event trees, the event decor crate and the rest).

Missing, per the growth and psychology skills ("place products at the decision moment", "multiple purchase pathways", "value communication", "social proof", "peak-end"):
1. **Timing.** Offers come on a clock, not when the player feels the pain. The game already knows the pain moments: `InsufficientFunds` at the supplier order, staff hire, upgrade, decor and land; staff energy under `TiredAt` (20); a long queue.
2. **Pathways.** There is no "+" next to the cash display, so a player who is short on cash has no direct route to the cash packs.
3. **Value in numbers.** The cards say what a product is, not what it is worth to this player. For example, a special tree sells for about $1,740, roughly 12× a Douglas Fir (wholesale 28 × 5).
4. **Social proof.** Nobody sees other players buying. Premium items are status items, but the status is invisible.
5. **Showcase.** The premium decor and special-tree models exist (uploaded today), but players only meet them inside a menu.

## 2. Guardrails (binding for every part)
- **Honest.** No fake discounts, no fake countdowns, no invented "only 3 left". Scarcity text only where it is real and comes from config (for example a fixed event end date). The roblox-growth-design guardrails apply: no dark patterns, no coercive scarcity, no "whale" targeting.
- **Calm.** At most **one** offer pop-up per 4 minutes across all sources, contextual ones included.
  - Never during the tutorial, layout mode or placement, never while another window is open, never within 60 s after a purchase.
  - "Not now" mutes that trigger for the rest of the session.
  - The X always closes the pop-up.
  - No pressure words ("Hurry", "Only now", "Last chance").
- **Server-authoritative.** The server decides eligibility: product ready with a non-zero ID, pass not owned, boost not full (RECEIPTCAP), VIP pending cap. The client only shows and asks for `Shop.Prompt`. Grants stay in the existing idempotent receipt path; this design adds **no** new products and **no** grant changes.
- **Targeting.** Triggers read game state only, never past spend.
- **Text.** All player text goes through `Localization.lua` keys (English launch). The audience is 16+ until the engagement threshold, but the kid-simple wording rule stays.
- **Measurement.** Each trigger logs custom analytics events `OfferShown` / `OfferTapped` with the trigger name. The purchases themselves are already in the Creator Dashboard. This allows a comparison of the triggers after two days of ad traffic.

## 3. The package, in order of value per hour of work

### P1, before the freeze (Sun 2026-12-06 12:00)

**A. Offers at the right moment (CM2-SHOPAPPEAL-a, M or L).** A server-side "offer budget" with priority rules replaces the pure clock. Triggers:

| # | Moment (server-detected) | Offer | Card text idea |
|---|---|---|---|
| A1 | `InsufficientFunds` on an order, hire, upgrade, decor or land | the smallest cash pack that covers the shortfall (else the "Best value" pack) | "Need $X more? Pinecone Purse gives $1,200." |
| A2 | queue ≥ 6 waiting, or a customer left because of waiting | Cash Rush (9 R$) | "Busy market! Double cash from sales for 30 min." |
| A3 | any staff member under `TiredAt` | Hot Cider Round (5 R$) | "Your team is tired. Everyone fully rested at once." |
| A4 | tutorial "Done" (once per player) | Treelord Starter Kit (49 R$, once per player) | "Great start! Starter Kit: $20,000 + 750 reputation." |
| A5 | first time the player opens the order list with a special or event tree visible | that tree | "Sells for about $1,740, about 12× a Douglas Fir." |
| A6 | none of the above in the last 5 min | the existing rotation (CM2-OFFERPOP) | unchanged |

The 4-minute global budget, the 60 s after-purchase pause and the per-session mute apply to all rows. A1 is also shown as a small inline button under the "Not enough cash" toast ("Get cash"). That inline button counts as a pathway, not a pop-up, so it is not limited by the budget.

**B. Pathways and value in numbers (CM2-SHOPAPPEAL-b, M).**
- A "+" button on the HUD cash display opens the shop on the Cash tab.
- Cash pack cards add "≈ N min of sales". N is computed from the player's sales rate over the last 10 minutes of this session; the line is hidden when there is not enough data.
- Pass cards get a personal line once there is data. Cash x2: "+$X today" (X = this session's sale cash). Instant Delivery: "Your orders waited N min today".
- Special and event tree cards: "Sells for about $X, Y× a Douglas Fir", computed from config.
- Premium decor cards and the offer pop-up show "+X% customers" as a large chip (DECORECON values).

**C. Social proof and celebration (CM2-SHOPAPPEAL-c, M).**
- When a premium decor, special tree, event tree, event decor crate or game pass is granted, every player in the server sees a short toast (4 s): "<DisplayName> got the Village Express!" with the product icon. The toasts are queued, at most one per 20 s per server.
- Cash packs, boosts and Hot Cider Round get no toast, to avoid showing off spend.
- The buyer gets a short celebration: sparkle burst plus sound, then a "Place it now" button for decor or "Order it now" for trees, so the value is felt within seconds (peak-end).

### P2, only if P1 is green before the freeze, else the first post-ad update
**D. Premium showcase in the world.** A small festive display at the market entrance shows 3 premium decor and the 2 special trees (existing uploaded models), with price tags and a ProximityPrompt "Look in shop". This puts the products at a high-foot-traffic point. It is world wiring, so it needs a Studio test.

### P3, after the ad (Thu 2026-12-10)
- **E. Try before buying:** a premium decor as a ghost on the player's own lot (reuses the PLACEGHOST code).
- **F.** Use the A/B timing test (Roblox Experiments) and price optimization only after there is data. Prices stay owner decisions.

## 4. Acceptance criteria (per row, for the planner)
- **a:**
  - each trigger A1-A5 fires in Studio from its real game state and prompts the right product;
  - the budget holds (two triggers within 4 min → one pop-up);
  - tutorial, layout mode, an open window and the 60 s after a purchase all suppress pop-ups;
  - "Not now" mutes a trigger for the session;
  - ineligible products (owned pass, full boost, ID 0) never show;
  - `OfferShown` / `OfferTapped` events log with the trigger name;
  - headless tests cover the budget and the eligibility rules.
- **b:**
  - "+" opens the Cash tab on desktop, phone and gamepad;
  - every number line is computed from real data, hidden without data and never negative;
  - the tree multiplier matches config.
- **c:**
  - one purchase → exactly one toast for every player in the server, even with two simultaneous purchases (queued);
  - no toast for cash, boosts or rest;
  - the celebration plays once per grant, also after a receipt retry on rejoin (no double toast);
  - the display name comes from the server.
- **All:** no new products or grants; Localization keys only; receipt tests unchanged and green; the full run passes in RC10.

## 5. Order in the pre-freeze queue (base-chat ruling)
After the current row (CM2-ROBUXID), the G9d-b + 32/33b triage and merge, and SAVETOLERANT:
1. **SHOPAPPEAL-a**
2. **-b**
3. **-c**
4. REBIRTH
5. SEASON2

P2-D is out of RC10 (base-chat ruling 2026-12-05 under the feature freeze: a new world feature); post-ad row CM2-P2D-SHOWCASE. The freeze rule is unchanged.
Studio note: a, b and c are UI work and need real rendering. Real-click checks stall overnight if the PC monitor turns off (15 min display timeout, see 2026-12-05 03:24); in that case they go to the morning batch or the RC10 live check.

## 6. Owner decisions needed
1. Replace the fixed 5-minute rhythm (CM2-OFFERPOP, owner 2026-11-30) with "moment first, at most one per 4 minutes, rotation as filler".
2. Show the buyer's display name to everyone in the server ("Max got the Village Express!"). Items and passes only, never cash.
3. SHOPAPPEAL a-c go before REBIRTH in the pre-freeze order.
