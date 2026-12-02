# Illustrated UI images — brief for ChatGPT (owner, 2026-11-30)

The owner makes these images with ChatGPT (image tool). They are **our own motifs**: never upload the reference-game screenshots to ChatGPT and never ask for "like game X". Labels are added by the game (localization), so **no text in any image**.

## How to make them
1. Open **one** ChatGPT chat for all images, so the style stays the same.
2. Send the **style prompt** once, then one item prompt after another ("next: …").
3. Download each as **PNG with transparent background**, 1024 × 1024, named exactly as in the table (e.g. `tile_shop.png`).
4. Put all files in `C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market\assets\ui\raw\` and tell Claude. Agents crop, scale, upload (`assets/ui/uploads.json`) and wire them (task CM2-UIREF-ICONS, PC-18).

**Delivered 2026-12-01 (PC-18 done):** the "Must have" icons came as one sheet, `assets/ui/raw/icon_sheet_1.png` (5×3 grid in table order), plus `ui_frames_sheet.png`, `garland_strip.png`, `snow_strip.png` and `title_banner_empty.png`; CM2-UIREF-ICONS cuts, cleans and wires them. `title_banner.png` is not used (baked text, too close to the reference; gitignored).

## Style prompt (send first)
> I need a set of game UI icons for my own cozy Christmas tree-selling game on Roblox. Style for every icon: glossy, chunky 3D cartoon illustration, soft studio lighting, warm Christmas colours (deep green, cranberry red, gold, cream, warm wood), a little snow where it fits, 3/4 front view, centred with a small margin, no text, no letters, no numbers, no background (transparent PNG), 1024×1024. Keep exactly this style for all following icons. Reply "ready".

## Must have (for the new HUD, Lot Manager and join screens)
| File | Item prompt |
|---|---|
| `tile_shop.png` | A small wooden Christmas market stall with a striped red-white awning, gifts and candy canes on the counter |
| `tile_quests.png` | A rolled-open parchment checklist with three green ticks, a red ribbon and a sprig of holly |
| `tile_gamepass.png` | A shiny gold-wrapped gift box with a big red bow, sparkles around it |
| `tile_layout.png` | A small fenced square of straw ground with three tiny Christmas trees in a row, seen from above at an angle |
| `tile_decorate.png` | A green Christmas wreath with a red bow, pine cones and berries |
| `tab_supplier.png` | A small green delivery truck loaded with fir trees |
| `tab_catalog.png` | An open book with a fir tree drawn on the page |
| `tab_pricing.png` | A brown paper price tag with a string and a gold coin |
| `tab_employees.png` | Three cheerful elf-hat workers' heads side by side (no faces of real people) |
| `tab_land.png` | A wooden sign post on a patch of snowy ground with a small shovel |
| `tab_analytics.png` | A small wooden easel with a rising green bar chart |
| `emblem_save.png` | A gold Christmas tree with a star inside a round cranberry-red badge |
| `icon_cash.png` | A small stack of gold coins with a green dollar-style bill (no symbols) |
| `icon_reputation.png` | A shiny gold star with a soft glow |
| `arrow_left.png` | A chunky cream-coloured left arrow button with a wooden rim (we mirror it for right) |

## Batch 2 (owner 2026-12-01): status, buttons, Lot Manager and save panel
Delivered as one sheet `assets/ui/raw/icon_sheet_2.png` (grid in table order, row by row), same style chat. Uses: quest rows (done / open / locked), error and "not possible" lines (replaces the red error glyph of CM2-KID3), taken plots, supplier species cards, stock-refresh pill, demand tag, order column, save cards, team-size tabs.
| File | Item prompt |
|---|---|
| `status_done.png` | A big glossy green round badge with a thick white check mark |
| `status_no.png` | A big glossy red round badge with a thick white cross (two crossed bars) |
| `status_open.png` | A small golden hourglass with red sand |
| `status_locked.png` | A small gold padlock with a red ribbon |
| `btn_close.png` | A square cranberry-red button with rounded corners and a thick white cross (two crossed bars) |
| `btn_trash.png` | A small cartoon trash bin with a lid |
| `btn_rename.png` | A wooden pencil with a red cap |
| `tree_douglas.png` | A full soft dark-green Christmas tree with dense short needles |
| `tree_fraser.png` | A slim Christmas tree with silver-green needles |
| `tree_noble.png` | A Christmas tree with clear layered blue-green branches |
| `tree_spruce.png` | A Christmas tree with icy blue needles and a little snow |
| `icon_timer.png` | A round wooden alarm clock with two gold bells |
| `icon_hot.png` | A small bright cartoon flame |
| `icon_order.png` | A wooden crate holding two small fir trees |
| `team_1.png` | One cheerful gingerbread figure |
| `team_2.png` | Two cheerful gingerbread figures side by side |
| `team_3.png` | Three cheerful gingerbread figures side by side |
| `team_4.png` | Four cheerful gingerbread figures side by side |

## Batch 3 (owner 2026-12-01): later-feature icons, staff, price moods, Advent
One sheet `assets/ui/raw/icon_sheet_3.png`, 6×3 grid in this order: the 9 "Later" icons below (`icon_storm` … `icon_decor_shop`), then `staff_cashier` (cartoon worker in a dark green coat and gold scarf behind a small wooden till), `staff_worker` (same outfit, carrying a fir tree), `staff_manager` (same outfit, holding a clipboard), `mood_bargain` (round cartoon face in a red knitted winter hat, big happy grin, star eyes), `mood_fair` (same face, warm smile), `mood_pricey` (same face, unsure frown), `mood_toohigh` (same face, cross and red-cheeked), `advent_door` (a small wooden calendar door with a gold star knob and a red ribbon), `advent_special` (a big gift box with a golden star on top and sparkles). Uses: Employees tab hire cards, Pricing tab sentiment (Bargain, Fair, Pricey, TooHigh), Advent calendar doors and the Dec 6 / Dec 24 specials, and the new features as they are built.

Store art (not game UI; the owner uploads it to the Roblox page himself): `assets/store/store_icon.png` (512×512) and `assets/store/store_thumb_1.png` … `store_thumb_3.png` (1920×1080), own motifs, no text, never like the reference game.

## Batch 4 (owner 2026-12-02): placement bar buttons
One sheet `assets/ui/raw/icon_sheet_4.png`, 3×2 grid in table order (row by row), same chat and style prompt, no text, transparent background (PC-25, task CM2-PLACEICONS). Uses: the "Placing <tree>" bar (Rotate, Row, Return, the spacing stepper, Place) and Rotate in the break-area bar. Done reuses `status_done.png` (batch 2); the species icon in the bar's header reuses `tree_*.png` (batch 2); no new image for either.
| File | Item prompt |
|---|---|
| `btn_rotate.png` | A chunky golden curved arrow going almost a full circle round, with a rounded arrow head |
| `btn_row.png` | Three small fir trees standing in a straight row on a dotted line |
| `btn_return.png` | A chunky cranberry-red curved back arrow (a U-turn pointing left) |
| `btn_place.png` | A small fir tree with a short downward arrow above it, landing on a round patch of straw |
| `btn_gap_less.png` | Two small fir trees close together with two small arrows pointing inward toward each other |
| `btn_gap_more.png` | Two small fir trees far apart with two small arrows pointing outward away from each other |

## Later (new features, same chat)
| File | Item prompt |
|---|---|
| `icon_storm.png` | A swirling snowstorm cloud with snowflakes and a gold coin |
| `icon_netting.png` | A Christmas tree wrapped in white netting |
| `icon_cocoa.png` | A steaming mug of hot chocolate with marshmallows |
| `icon_radio.png` | A small vintage wooden radio with a holly sprig |
| `icon_track_jolly.png` | Two golden jingle bells with a red ribbon |
| `icon_track_calm.png` | A large soft snowflake |
| `icon_track_dreamy.png` | A crescent moon with small stars |
| `icon_track_merry.png` | A small red gift with a green bow |
| `icon_decor_shop.png` | A basket full of Christmas ornaments and lights |

Frames, buttons, garland and snow edges are made in Figma by Claude (we already have them); they are not needed from ChatGPT.
