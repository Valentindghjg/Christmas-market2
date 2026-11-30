# UI layout from the reference screenshots (owner, 2026-11-30)

Status: **pending — design in Figma first, with the owner, in a fresh Opus session; no agents for the design step.** Only after the owner approves the Figma screens does `hasseln` build them (tasks from the spawn/UI planner entry in `docs/CLAUDE_BACKLOG.md`).

Screenshots (local only, not in Git — third-party images, the repository is public): `docs/art/ui-reference/ref-1-plot-picker.webp`, `ref-2-save-panel.webp`, `ref-3-hud.webp`, `ref-4-lot-manager.webp`. If they are missing on another PC, ask the owner to send them again.

## The rule
- **Structure: follow the screenshots very closely** (owner: "ziemlich exakt", Lot Manager "wirklich exakt"): same element types, positions, sizes, grouping, order and flow. First-time players must find everything at once. Big elements, short sentences (kid-simple rules in PRODUCT_SPEC stay).
- **Art: our own.** Colours, frame graphics, icons, pictures, fonts and wording are ours (our cream/wood/garland festive style, Figma file `tdqR6YjMoXikKkTFAGLCb7`). Never copy the reference's images, icons or exact look (PRODUCT_SPEC; Claude's rules forbid recreating another game's look).
- **Illustrated icons:** like the reference, the HUD tiles get picture icons, not line icons. Plan: the planner writes a prompt list of **our own** motifs; the owner generates them with ChatGPT (transparent PNG); agents crop, upload (`assets/ui/png`, `assets/ui/uploads.json`) and wire them. Our current icons are placeholders until then.

## Screen 1 — plot picker (on join, camera in the air)
- Camera hovers above the village, framed on one plot; the character is not on the ground yet.
- Top centre: big outlined title "Choose your lot" (wording ours), under it "Plot N of 6".
- Left and right edge, mid-height: large square arrow tiles (◀ ▶); keys ←/→ and A/D also browse; the camera glides to the next plot; wraps around.
- A floating label over the plot ("Available" / owner name).
- Bottom centre: framed card ~40 % wide: big status word (Available, green), one short line (where the plot is), one huge green "Select" button, small hint "← → or A / D".
- Taken plots cannot be selected (button disabled, status word changes).

## Screen 2 — save panel (camera still in the air over the chosen plot)
- Right side, tall framed panel ~40 % of the width, full height minus margins.
- Big title ("Your tree lots"), subtitle ("Pick a save to start on this plot").
- Row of 4 size tabs: Solo, Duos, Trios, Quads (active = green fill).
- Save card per save: round emblem (tree icon) left, name big, one stat line "Day · $cash · ★ rating · region", "Rename" button top-right of the card, huge green "Start" button, red trash button beside it.
- Full-width gold "+ Create new save" button under the cards.
- First-time player (no saves): only one big Start (creates a solo save, no naming) → 2 taps in total (Select, Start).
- Only after Start does the character appear at the lot.

## Screen 3 — HUD (in game)
- Left column, upper-middle: big illustrated tile buttons with label: Shop, Quests (side by side), Gamepass (wide tile under them). **No Travel.**
- Top right, stacked pill cards: Cash ($), Reputation (★ number), Lot status (OPEN in green).
- Bottom centre: two square action tiles with key-cap badges: Layout [L], Decorate [B].
- **No Menu button and no Hide button** (owner).
- World labels over trees stay (name, size, height, price).

## Screen 4 — Lot Manager (opened at the lot computer) — copy the structure exactly
- Large framed window (~80 % width, ~85 % height), garland with snow along the top edge.
- Header bar: title plaque top-left ("Lot Manager" with icon), company name next to it, cash amount top-right, red square close X.
- Left column: big tab tiles with icon + label, stacked: Tree Supplier, Catalog, Pricing, Employees, Land, Analytics. Active tab = gold/yellow, others green.
- Centre, Tree Supplier tab:
  - Header "Tree Supplier" + a "Stock refresh mm:ss" pill.
  - Two mode buttons: Buy trees / Sell back (· %).
  - Box "Recommended order" (one-line list of what it adds) with one big gold "Add to order · $x" button.
  - Per species a card: name big + rarity on the right; one row per size: size word, height range, "$x each · n available", optional demand tag, and big − / quantity / + / MAX controls.
- Right column "Your order": item list, "n trees", big "Total $x", one line delivery/stand info, big "Place order" button, and "Recent orders" (last 4) at the bottom.
- Everything big, short sentences, no paragraphs.

## Afterwards
When the owner approves the Figma screens: the planner turns this file plus the Figma node IDs into the build tasks (spawn task, UIREF-LM, UIREF-HUD, UIREF-ICONS), and the reminder in `.claude/owner-reminder.md` is cleared.
