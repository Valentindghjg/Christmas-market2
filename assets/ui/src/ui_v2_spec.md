# UI v2 "festive" — design spec from the owner-approved Figma file

Figma: https://www.figma.com/design/tdqR6YjMoXikKkTFAGLCb7 (page "UI v1"; v2 frames: "v2 HUD — placing trees" node 7:164, "v2 Lot Manager — Supplier" node 9:244; icon components node 2:66). Owner verdict (chat 2026-11-28): "das Bild ist perfekt, das ist ein Meisterwerk". v1 frames (3:2, 4:82) are superseded.

## Palette (v2)
cream #FFF8EC (window panel), card #FFFBF4 (buttons, rows, cards), sand #EAD9BC (segmented/stepper wells), lip #D9C29C (bottom lip of cream buttons), border #CDB58C,
text #3A2A1C, muted #7A6550, caramel #C8832F (primary fill / active), caramel lip #8E5519, caramel dark #6B3F14 (stroke on primary + text stroke on white button text),
wood light #B6834F → wood #9A6A40 (vertical gradient, window frame), wood dark #6E4626 (frame stroke), plaque #8A5A33 → #6A4223 with stroke #4E2E15, plaque text #FFF3DF with dark stroke,
pine #3F6B4E / #527F5F (garland), cranberry #B23A32 (bows, close button, badge for advent/daily) with lip #7E2620, sage #5F8A5A (Open badge, toggle on, High demand), brick #A8553F (Low demand), snow #FFFFFF with shade #C9D9E7.

## Type
Figma uses Fredoka; in Roblox use `Enum.Font.FredokaOne` (Font.fromEnum) for titles, buttons, numbers and labels; body/caption may use Builder Sans Medium if FredokaOne is too heavy at 12-13 px (planner decides). Title plaque text 22-26 px with a dark outline (UIStroke on text, #4E2E15, ~2.5 px). White text on caramel buttons has a thin dark outline (#6B3F14).

## Components (what the screens are built from)
- **Festive window** (every modal window: Lot Manager, Shop, Quests, Saves, Team, Find players, Music, Advent, Event, Daily reward, dialogs): wood frame (rounded 22, 12 px wide, gradient, dark stroke, big soft drop shadow) around a cream panel (rounded 14, border). **Snow cap** along the whole top edge overhanging ~5 px each side, ~16 px above the top. **Garland** (pine circles with string lights, cranberry bows at each swag join) hanging just under the top edge inside the frame. **Title plaque** (dark wood, icon + title in outlined cream text) centered, overlapping the top edge. **Close** = chunky cranberry square button with white X at the top-right corner, overlapping the frame.
- **Chunky button**: rounded 12, 2 px stroke, a darker 4 px bottom lip (in Roblox: a darker frame 4 px lower behind the button, or UIGradient hard stop), small drop shadow. Kinds: primary (caramel, white outlined text, optional white icon), secondary (card + lip), disabled (sand, muted). Pressed = lip shrinks (button moves down 2-3 px).
- **Rail tile** (Lot Manager, Shop, Quests): 220×60 card with lip; icon inside a rounded badge (active: caramel badge + white icon, else beige badge + dark caramel icon); label 18 px; active tile caramel stroke 3 px and warm fill #FFEBC8; a small snow cap on top of each tile.
- **Rail secondary group**: one card with lip holding rows icon + label (Saves, My team, Find players, Music, Hide HUD), 15 px.
- **Status sign**: festive window style small (wood frame + snow cap, no garland): company 19 px bold + "Plot n" muted; green chunky "Open" pill; stats row with caramel circle badges (white icons) for cash, reputation (value + count), day (Day n + clock).
- **Mini cards** (right column, Advent calendar / Daily reward): card with lip + small snow cap, cranberry icon badge, title + subtitle.
- **Toast**: pill card with lip, sage circle icon badge, text 15 px.
- **World label**: card with dark wood 2 px stroke and lip; name + size muted; price 17 px dark caramel.
- **Placement bar**: festive window style (wood frame, snow cap, garland) at the bottom, title plaque "Placing <species>" at its top-left; row: size segmented control (sand well; selected = caramel chunky segment with white outlined text and count), Rotate (secondary chunky + key cap "R"), "Plant in a row" toggle (sage when on), gap stepper (sand well with small chunky −/+), spacer, Done (secondary), Place tree (primary with check icon); second row: info icon + hint, right "Bay n · k trees waiting" in dark caramel. Keep ≥ 24 px from the screen bottom.
- **Lot Manager tabs**: chunky tabs with icon badge; active = caramel fill, white outlined text, orange badge.
- **List rows**: card + lip, light pine-tinted icon badge (#DCEBDD) with pine tree icon, name 17 px + coloured demand chip (sage/muted/brick, white text), sub-line muted 13 px, chunky stepper right; locked rows faded (75 %) with an unlock hint.
- **Cart footer**: warm sand card #F4E6CC with lip, "Cart · n trees" bold + total muted, secondary + primary chunky buttons.

## Image assets needed (everything else is code: UICorner, UIStroke, UIGradient, layered frames)
Render from the SVG sources below to PNG, upload as images, tint in code where marked:
1. **Icons** (34): white strokes on transparent, 96×96 (from the 24-grid sources, stroke 2.4 at 24 px), tinted with ImageColor3.
2. **Snow strip tile**: tileable horizontally (flat top full width, bumpy bottom with drips), height 32 at 1x, tile width 120; plus left and right rounded end pieces (or clip the strip with UICorner on a container).
3. **Garland tile**: one swag of 200×34 with half a bow at each end so tiles join into full bows; tiled horizontally (ScaleType Tile, TileSize = (200, 34)).
SVG sources for icons and the snow/garland generators: `ui_v2_svgs.js` next to this file.
