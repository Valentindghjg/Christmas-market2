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
