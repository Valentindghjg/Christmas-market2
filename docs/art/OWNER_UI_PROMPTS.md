# UI-Bilder: Prompts für ChatGPT (Owner, ab 2026-12-03)

Planner 2026-12-03 (DECISION_LOG "2026-12-03 — owner: "Owned" picture, larger supplier rows"); PC-36 in `docs/CLAUDE_BACKLOG.md`; Task CM2-OWNEDART. Weitere UI-Bilderwünsche kommen hier als Batch 13, 14 … dazu (gleiches Format). Batch 13 (Events): Owner 2026-12-04. Batch 14 (Deko-Abzeichen): Owner 2026-12-05, PC-46.

## Kurz für dich (Deutsch)
1. Den alten Icon-Chat (Batch 1-11) nehmen, dann passt der Stil von selbst. Sonst zuerst den **Stil-Prompt** aus `docs/art/OWNER_ADVENT_DECOR_PROMPTS.md` schicken und auf "ready" warten.
2. Den Prompt von **Batch 12** unten als einen Block schicken.
3. Das Blatt als **PNG mit transparentem Hintergrund** herunterladen und in `C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market\assets\ui\raw\` legen. Den Namen, den ChatGPT vergibt, darfst du lassen (wie bei PC-35); der Agent benennt es in `icon_sheet_12.png` um.
4. Prüfen, bevor du speicherst: **kein Text, keine Buchstaben, kein Haken-Wort** auf dem Knopf (das Wort "Owned" schreibt das Spiel selbst darüber); die zwei Bilder stehen nebeneinander mit Abstand. Wenn eins nicht passt: "Redo only item N, keep everything else identical".
5. Im Chat schreiben: "PC-36: Blatt 12 liegt in assets/ui/raw". Danach schickt dir der Chat einen Upload-Befehl (wie PC-33), den du ausführst.
- Bis das Bild da ist, zeigt das Spiel den heutigen braunen "Owned"-Knopf.
- Abgabe für das Release am So 2026-12-06: bis **Sa 2026-12-05 12:00**; später kommt es mit dem ersten Update nach der Werbung.

## Batch 12: "Owned" button and check badge
Sheet `icon_sheet_12.png`, **2×1 grid** (1536×1024, two cells of 768×1024), cut into 2 files, transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `btn_owned.png` | a wide rounded pill button plate, fresh deep green, glossy top highlight, thin gold rim, chunky darker-green lip at the bottom, the middle plain and empty | the button skin of every owned state; the game writes "Owned" / "Bought" / "Yours!" over it (stretched as a 9-slice, so the middle must stay plain) |
| 2 | `badge_owned.png` | a round green seal with a thin gold rim and a big chunky cream check mark, one small sparkle | the corner badge on an owned shop card's picture |

Prompt (copy as one block):
> Next, one sheet image, 1536×1024, a 2×1 grid of two separate game UI pieces side by side, each centred in its cell with clear empty space between them, same style, transparent background, no text, no letters, no numbers:
> 1. A wide rounded pill-shaped game button plate, about three times as wide as tall, seen straight from the front, fresh deep Christmas green with a glossy highlight along the top, a thin gold rim and a chunky darker-green lip at the bottom edge; the middle of the button is completely plain and empty (no icon, no check mark, no text).
> 2. A round glossy green seal badge seen straight from the front, a thin gold rim, a big chunky cream-white check mark in the middle and one small gold sparkle at its upper right.

## For the agents (English)
- Cutting: `tools/ui` pipeline like CM2-SHOPART6 / CM2-DECOPICS (`cut_raw.py`, ART_NAMES), names `btn_owned`, `badge_owned`; art keys `art_btn_owned` (9-slice: slice fields like `art_btn_green`) and `art_badge_owned`. Raw sheet stays an untracked owner file. Upload is owner-only (PC entry with the command, like PC-37).
- Wiring and the fallback: CM2-OWNEDART in `docs/CLAUDE_BACKLOG.md` and its plan.

## Batch 13: Events (owner 2026-12-04 16:35: "immer noch keine Bilder für Events")
Kurz für dich (Deutsch): im selben Icon-Chat den Prompt unten als **einen** Block schicken; das Blatt als PNG mit transparentem Hintergrund in `assets\ui\raw\` legen, den Namen von ChatGPT lassen (der Agent benennt es in `icon_sheet_13.png` um); prüfen: kein Text, keine Zahlen, keine Buchstaben, sechs Bilder in Tabellen-Reihenfolge mit Abstand; sonst "Redo only item N, keep everything else identical". Dann im Chat: "Batch 13 liegt in assets/ui/raw". Bis dahin bleibt alles wie heute. Abgabe für das Release: bis **Sa 2026-12-05 12:00**, sonst mit dem ersten Update.

Sheet `icon_sheet_13.png`, **3×2 grid** (1536×1024, six cells of 512×512), cut into 6 files of 1024×1024, transparent background, no text.
| # | File | What it shows | Used where (today) |
|---|---|---|---|
| 1 | `event_candlelight.png` | a cluster of three lit cream candles in a small fir wreath with gold ribbon and warm glow | Candlelight Market (Advent 1): the event window header and the Candlelight Pack row (today a flat "event" glyph, rows have no picture) |
| 2 | `event_frost.png` | a big pale-blue ice crystal snowflake over a small frosted fir, icicles, cold sparkle | Frost Market (Advent 2): header and Frost Pack row |
| 3 | `event_fair.png` | a small red-and-cream striped fair tent with a gold pennant, a gift pile and a sled in front | Winter Fair (Advent 3): header and Fair Pack row |
| 4 | `event_christmaseve.png` | a glowing gold star above a tiny snowy village roof line at night-blue dusk, a red bow | Christmas Eve Market (Advent 4): header and Christmas Eve Pack row |
| 5 | `community_boost.png` | three cheerful gingerbread figures waving around a stack of gold coins with a glowing sparkle | the "Join our community!" pop-up (x2 cash for 30 min; today text only) |
| 6 | `vip_guest.png` | an elegant black top hat with a gold band and a holly sprig, a gold-topped walking cane leaning on it | the "A VIP guest is here!" toast (today the generic green check badge) |

Prompt (copy as one block):
> Next, one sheet image, 1536×1024, a 3×2 grid of six separate icons in exactly this order, row by row, left to right, each centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. Three lit cream-white candles of different heights standing in a small round fir wreath with red berries and a gold ribbon, warm golden candle glow.
> 2. A big glossy pale-blue ice-crystal snowflake hovering above a small frosted fir tree with tiny icicles, cold white sparkles around it.
> 3. A small Christmas fair tent with a red-and-cream striped roof and a little gold pennant on top, a pile of wrapped gifts and a small wooden sled in front, a little snow on the roof.
> 4. A big glowing gold star shining above a tiny row of snowy village rooftops with warm lit windows, a deep blue evening glow behind the roofs, a small red bow under the star.
> 5. Three cheerful gingerbread figures with white icing trim standing side by side and waving, gathered around a small stack of gold coins with a bright gold sparkle.
> 6. An elegant black top hat with a shiny gold band and a sprig of holly, a gold-topped dark walking cane leaning against it, a little snow on the hat brim.

For the agents (English)
- Cutting: `tools/ui` pipeline (`cut_raw.py`, ART_NAMES), rename the owner's file to `icon_sheet_13.png` first; names as in the table, art keys `art_<file name>`. Raw sheet stays an untracked owner file; upload is owner-only (PC entry with the command, like PC-37).
- Wiring needs a follow-up task (proposed id CM2-EVENTART; the backlog planner adds it and the PC entry): `UiTheme.ArtIcons` entries for the four event emblems (header icon chosen by the running event id Advent1..4, row picture by item key), a picture slot in the community pop-up and the VIP toast badge; until the art is ready every screen keeps today's look (tinted icon or no picture). The event header may map `event` to `art_tile_event` (Batch 5) in the meantime.
- Not in this batch (art exists): the snowstorm banner warning and active phase (`art_icon_storm`), Advent doors and Limited tag (Batches 5 and 8), event decor (Batches 9-11), the daily reward button (`art_tile_gamepass`). There is no bus feature in the code.

## Batch 14: "+X% customers" badge (owner 2026-12-05 ~01:35, PC-46, optional)
Kurz für dich (Deutsch): im selben Icon-Chat den Prompt unten als **einen** Block schicken; als PNG mit transparentem Hintergrund in `assets\ui\raw\` legen, Name egal (der Agent benennt es in `icon_sheet_14.png` um); prüfen: **kein Text, keine Zahl, kein %-Zeichen, kein Personen-Symbol**, die Mitte der Pille leer; sonst "Redo, keep everything else identical". Dann im Chat: "PC-46: Batch 14 liegt in assets/ui/raw". Bis dahin zeigt das Spiel die goldene Code-Pille (CM2-DECORBADGE). Abgabe für das Release: bis **So 2026-12-06 10:00**, sonst mit dem ersten Update.

Sheet `icon_sheet_14.png`, **1×1** (1536×1024), one piece, cut into `decor_badge.png` (9-slice, 600×200 like `btn_owned`), transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `decor_badge.png` | a wide glossy gold pill plate, three times as wide as tall, thin deep-red rim, chunky darker-gold lip at the bottom, a small holly sprig on the left end, a tiny white sparkle on the right end, the middle plain and empty | the plate under "+X% customers" on decor shop and crate cells; the game draws the people icon and the number over it (stretched as a 9-slice, so the middle must stay plain and the ends small) |

Prompt (copy as one block):
> Next, one image, 1536×1024, a single game UI piece centred with at least 150 pixels of empty space on every side, same style as the earlier sheets, transparent background, no text, no letters, no numbers, no percent sign, no person or people symbol:
> A wide rounded pill-shaped badge plate, exactly three times as wide as tall, seen straight from the front, warm glossy Christmas gold with a soft highlight along the top, a thin deep-red rim and a chunky darker-gold lip at the bottom edge; a small holly sprig with two red berries tucked on the left end and one tiny white sparkle on the right end, both kept small and close to the ends; the middle of the plate is completely plain and empty, with a faint warm glow around the whole plate.

For the agents (English)
- Cutting and wiring: CM2-DECORBADGE-ART in `docs/CLAUDE_BACKLOG.md` (`cut_raw.py` SOURCES row 1×1 `names = ["decor_badge"]`, `LAYOUTS["decor_badge"] = ("slice", (600, 200), (100, 60, 500, 140))`); art key `art_decor_badge`; no code change, `UiTheme.decorBadgeSkin` picks it once ready. Raw sheet stays an untracked owner file; upload is owner-only (PC-46, then the chat sends the upload command).

## Batches 15-17: CM2-SHOPAPPEAL and the 15 new Robux products (owner 2026-12-05 ~16:00, base chat)
Owner, verbatim: „Bevor aber für die neuen Sachen, die jetzt hinzukommen, Claude wieder eigene UI erstellt, mache ich Fotos für ChatGPT. Ist egal, ob es 30 Fotos sein müssen. Gib mir nur die Prompts.“
Kurz für dich (Deutsch): Alles im alten Icon-Chat machen. Jedes Bild als PNG mit transparentem Hintergrund in `assets\ui\raw\` speichern, unter dem Dateinamen aus der Tabelle. Prüfen: kein Text, keine Zahlen; sonst „Redo, keep everything else identical“. Danach im Chat: „Batch 15-17 liegen in assets/ui/raw“. Abgabe für RC10 bis **So 2026-12-06 10:00**; was später kommt, geht ins erste Update.

### Batch 15: shop-appeal pieces (one sheet, 3×2, 1536×1024, cells 512×512) → `icon_sheet_15.png`
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `btn_cash_plus` | round glossy green button, thin gold rim, chunky cream plus symbol | the "+" next to the HUD cash (SHOPAPPEAL-b) |
| 2 | `offer_cash` | open red velvet coin purse overflowing with gold coins, sparkle | the "Need more cash?" offer and the "Get cash" button (SHOPAPPEAL-a) |
| 3 | `chip_clock` | small gold stopwatch with a holly sprig | the "≈ N min of sales" line (b) |
| 4 | `chip_trend` | stack of gold coins with a chunky green up arrow | the "+$X today" line (b) |
| 5 | `chip_multiplier` | a big sparkling golden fir next to a small plain green fir | the "Y× a Douglas Fir" line (b) |
| 6 | `toast_star` | a gold star medal with a red ribbon and confetti | the icon of the server-wide purchase toast (c) |

### Batch 16: toast plate and celebration effects (one sheet, 2×2, 1024×1024, cells 512×512) → `icon_sheet_16.png`
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `toast_plate` | wide festive banner plate, cream middle, gold frame, holly at both ends, plain middle (9-slice) | the background of the purchase toast (c) |
| 2 | `fx_sparkle` | a single four-point white-gold star sparkle with soft glow | particle texture of the celebration (c) |
| 3 | `fx_confetti` | one curly ribbon of red and gold confetti | particle texture of the celebration (c) |
| 4 | `fx_burst` | a soft round burst of golden light rays, transparent centre | behind the product picture in the celebration (c) |

### Batch 17: product pictures, one image each (1024×1024) → `product_<Key>.png`
Each one uses the attached render of our own 3D model as the design reference, so the picture matches the game.
| # | File | Reference render to attach |
|---|---|---|
| 1 | `product_DecorLanternBoardwalk.png` | `assets\art\previews\Decor\DecorLanternBoardwalk.png` |
| 2 | `product_DecorFarmTruck.png` | `assets\art\previews\Decor\DecorFarmTruck.png` |
| 3 | `product_DecorSnowGlobe.png` | `assets\art\previews\Decor\DecorSnowGlobe.png` |
| 4 | `product_DecorWorkshopElf.png` | `assets\art\previews\Decor\DecorWorkshopElf.png` |
| 5 | `product_DecorToyTrain.png` | `assets\art\previews\Decor\DecorToyTrain.png` |
| 6 | `product_DecorSnowMaker.png` | `assets\art\previews\Decor\DecorSnowMaker.png` |
| 7 | `product_DecorFatherChristmas.png` | `assets\art\previews\Decor\DecorFatherChristmas.png` |
| 8 | `product_DecorPhotoCorner.png` | `assets\art\previews\Decor\DecorPhotoCorner.png` |
| 9 | `product_DecorVillageExpress.png` | `assets\art\previews\Decor\DecorVillageExpress.png` |
| 10 | `product_TreeFrostcrown.png` | `assets\art\previews\Trees\FrostcrownFir\Large.png` |
| 11 | `product_TreeHollyberry.png` | `assets\art\previews\Trees\HollyberrySpruce\Large.png` |
| 12 | `product_EventTreeCandlelight.png` | `wt-evm\assets\art\previews\Trees\CandlelightFir\Large.png` (branch wip/CM2-EVENTROBUX-m) |
| 13 | `product_EventTreeStarlight.png` | `wt-evm\assets\art\previews\Trees\StarlightSpruce\Large.png` |
| 14 | `product_EventTreeSnowberry.png` | `wt-evm\assets\art\previews\Trees\SnowberryPine\Large.png` |
| 15 | `product_EventDecorPack.png` | none (no model): a wooden gift crate with Advent candle decorations peeking out |

For the agents (English)
- Cutting: `tools/ui` pipeline. Batch 15 is a 3×2 icon sheet and Batch 16 a 2×2 sheet; cut both with `cut_raw.py` as for Batch 13. `toast_plate` is a 9-slice like `btn_owned`. Batch 17 files are single pictures, resized to 512×512.
- Art keys: `art_<file name>`. The `product_<Key>` pictures replace the missing card pictures of those 15 products in the shop, the offer pop-up and the toast.
- Raw files stay untracked owner files. Upload is owner-only: a PC entry with the upload command.
- These pictures may also become the product images in the Creator Hub, which makes the Roblox purchase dialog show them. That is an owner step in the Hub.
- **No Claude-drawn art for SHOPAPPEAL** (owner): code builds the layouts with these art keys. Until the art is uploaded, every new piece falls back to today's UiKit look (tinted icon or plain plate), never a new self-drawn picture.

## Batches 18-20: Winter market (planner-high 2026-12-05, CM2-SEASON2-D; PC-47; renumbered from 15-17 at the SEASON2 chain merge, because SHOPAPPEAL took 15-17)
Kurz für dich (Deutsch): im selben Icon-Chat die drei Prompts unten **nacheinander** als je einen Block schicken; jedes Blatt als PNG mit transparentem Hintergrund in `assets\ui\raw\` legen (der Agent benennt sie in `icon_sheet_18.png`, `_19`, `_20` um); prüfen: kein Text, keine Zahlen, keine Buchstaben, acht Bilder in Tabellen-Reihenfolge mit Abstand; sonst "Redo only item N, keep everything else identical". Bis Di 2026-12-15. Ohne Bilder zeigt das Spiel einfache Symbole.

Each sheet: **4×2 grid**, 1536×1024 (eight cells of 384×512), cut into 8 files of 1024×1024, transparent background, no text. Style: the same cosy chunky icon style as Batches 1-13, but winter / New Year instead of Christmas (no Christmas trees, no Santa). Design and keys: `docs/plans/CM2-SEASON2.md` ("The 16 goods", "Winter decor", "UI pictures").

Batch 18 (`icon_sheet_18.png`, files `good_<snake_id>.png`): 1 firewood_bundle, 2 wool_scarf, 3 snow_shovel, 4 wooden_sled, 5 knit_mittens, 6 snow_boots, 7 ice_skates, 8 snowshoes.
> Next, one sheet image, 1536×1024, a 4×2 grid of eight separate icons in exactly this order, row by row, left to right, each centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. A bundle of split firewood logs tied with rope, a little snow on top. 2. Two cosy striped wool scarves, red and cream, loosely folded. 3. A red snow shovel with a wooden handle stuck in a small snow pile. 4. A classic wooden sled with red runners. 5. A pair of knitted mittens with a snowflake pattern. 6. A pair of warm brown snow boots with fur cuffs. 7. A pair of white ice skates with laces tied together. 8. A pair of crossed wooden snowshoes with leather straps.

Batch 19 (`icon_sheet_19.png`): 1 winter_jacket, 2 toboggan, 3 ski_set, 4 snowboard, 5 sparkler_box, 6 rocket_bundle, 7 firework_fountain, 8 firework_battery.
> Next, one sheet image, 1536×1024, a 4×2 grid of eight separate icons in exactly this order, row by row, left to right, each centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. A puffy padded winter jacket in deep blue with a fur hood. 2. A long curved wooden toboggan with a rope handle. 3. A pair of crossed skis with two ski poles. 4. A colourful snowboard standing upright. 5. An open box of golden sparklers with two of them lit and sparkling. 6. A small bucket holding three colourful firework rockets on sticks. 7. A cone-shaped firework fountain spraying gold and silver sparks. 8. A big square firework battery of many tubes with colourful bursts rising from it.

Batch 20 (`icon_sheet_20.png`): 1 `event_newyear`, 2 `event_icefestival`, 3 `event_snowgames`, 4 `decor_winter_snow_lantern`, 5 `decor_winter_ice_sculpture`, 6 `decor_winter_countdown_clock`, 7 `decor_winter_snow_castle`, 8 `season_winter`.
> Next, one sheet image, 1536×1024, a 4×2 grid of eight separate icons in exactly this order, row by row, left to right, each centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. Colourful fireworks bursting over a tiny snowy village roof line at night. 2. A glossy blue ice crystal crown with small icicles and cold sparkles. 3. A wooden sled race flag and a small snowball pile with a gold medal. 4. A snow lantern: a cone of stacked snowballs glowing warmly from a candle inside. 5. An elegant swan carved from clear blue ice on a snowy base. 6. A tall old town clock with the hands near midnight, gold rim, a little snow and confetti. 7. A small snow castle with towers and a little blue flag. 8. A big white snowflake with a small golden firework burst behind it.

For the agents (English): cutting with `tools/ui` (`cut_raw.py`, ART_NAMES), art keys `art_<file name>`; raw sheets stay untracked owner files; upload owner-only (PC entry filed by CM2-SEASON2-c); wiring and fallback: CM2-SEASON2-c; decor cells 4-7 are cut as `decor_<Id>` to match `art_decor_<Id>` (`decor_WinterSnowLantern`, `decor_WinterIceSculpture`, `decor_WinterCountdownClock`, `decor_WinterSnowCastle`).

## Batch 21: Radio window (owner 2026-12-06, live game v598, base chat; task CM2-LIVEFIX1)
Kurz für dich (Deutsch): im selben Icon-Chat den Prompt unten als einen Block schicken; das Blatt als PNG mit transparentem Hintergrund in `assets\ui\raw\` legen (der Agent benennt es in `icon_sheet_21.png` um). Prüfen: kein Text, keine Zahlen, keine Buchstaben, sechs Bilder in Tabellen-Reihenfolge mit Abstand; sonst "Redo only item N, keep everything else identical". Danach im Chat: "Blatt 21 liegt in assets/ui/raw". Bis das Bild hochgeladen ist, zeigt das Radio die heutigen Symbole.

Sheet `icon_sheet_21.png`, **3×2 grid** (1536×1024, six cells of 512×512), cut into 6 files, transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `radio_jolly` | a golden jingle bell with a red bow and bouncing music notes | the Jolly tile of the radio window |
| 2 | `radio_calm` | a steaming cocoa mug next to a small lit candle | the Calm tile |
| 3 | `radio_dreamy` | a crescent moon with little stars over soft snowy hills | the Dreamy tile |
| 4 | `radio_merry` | a wrapped red gift with a gold ribbon and music notes rising from it | the Merry tile |
| 5 | `radio_off` | a speaker with a small red cross beside it (muted) | the Off tile |
| 6 | `radio_header` | a festive old wooden radio with a holly sprig on top | the radio window's title plaque |

Prompt (copy as one block):
> Next, one sheet image, 1536×1024, a 3×2 grid of six separate icons in exactly this order, row by row, left to right, each centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. A shiny golden jingle bell with a red bow, with a few bouncing music notes around it. 2. A steaming mug of hot cocoa with whipped cream next to a small lit candle. 3. A crescent moon with a few twinkling stars above soft rolling snowy hills. 4. A wrapped red gift box with a gold ribbon and music notes rising from it. 5. A chunky speaker seen from the side with a small red cross beside it, meaning muted. 6. A festive old-fashioned wooden radio with round knobs and a holly sprig with red berries on top.

For the agents (English)
- Art keys `art_radio_jolly`, `art_radio_calm`, `art_radio_dreamy`, `art_radio_merry`, `art_radio_off`, `art_radio_header` (all 64×64 logical, `tint = false`).
- Wiring now (CM2-LIVEFIX1): `UiTheme.PendingArt` maps icon names `radiojolly` … `radioheader` to these keys, `UiTheme.IconFallback` to today's glyphs; no ART_NAMES or manifest entry before the sheet exists (the `ui_assets check` would fail).
- Cut (separate step when the sheet arrives): `cut_raw.py` SOURCES/LAYOUTS as for Batch 15 (3×2, cells 512×512), then add the six names to ART_NAMES in `tools/ui/lib/Pipeline.luau` and raise the `requiredNames` count test by 6. Raw sheet stays an untracked owner file; upload is owner-only (PC entry with the command).

## Batch 22: big buttons and daily-reward tiles (owner live findings 2026-12-06, base chat; task CM2-HOTFIX1-B, cut and wiring CM2-ART22)
Kurz für dich (Deutsch): den Prompt unten (vom Base-Chat festgelegt, du hast ihn schon) im selben Icon-Chat als einen Block schicken; das Blatt als PNG mit transparentem Hintergrund in `assets\ui\raw\` legen (der Agent benennt es in `icon_sheet_22.png` um). Prüfen: kein Text, keine Zahlen, keine Buchstaben, sechs Bilder in Tabellen-Reihenfolge mit Abstand, Mitte jeweils leer; sonst "Redo only item N, keep everything else identical". Danach im Chat: "Blatt 22 liegt in assets/ui/raw". Bis dahin: Pick, "Let's go!" und OK tragen die vorhandenen grünen/goldenen Knöpfe (CM2-HOTFIX1-B), die Tages-Kacheln bleiben wie heute.

Sheet `assets/ui/raw/icon_sheet_22.png`, **3×2 grid** (1536×1024, six cells of 512×512), cut into 6 files, transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `btn_big_green` | wide green pill, gold rim, 3:1, plain middle (9-slice) | Pick and the green lot-picker/save-panel buttons |
| 2 | `btn_big_wood` | same shape, polished caramel wood, gold rim (9-slice) | "Let's go!", "OK" and the flat primary buttons of notice dialogs |
| 3 | `day_tile` | square cream card, gold frame, holly top-left (9-slice) | daily reward tile, normal |
| 4 | `day_tile_today` | same, glowing gold, red bow on top | today's tile |
| 5 | `day_tile_claimed` | same, pale, green check badge bottom-right | claimed tile |
| 6 | `day_tile_big` | same, red frame with gold trim, small gift top-right | Day 7 |

Prompt (copy as one block, verbatim):
> Next, one sheet image, 1536×1024, a 3×2 grid of six separate game UI pieces in exactly this order, row by row, left to right, each centred in its 512×512 cell with clear empty space between cells, same style as the earlier sheets, transparent background, no text, no letters, no numbers: 1. A wide rounded pill button, exactly three times as wide as tall, seen straight from the front, rich glossy evergreen green with a soft light highlight along the top, a thin warm-gold rim and a chunky darker-green lip at the bottom edge; the middle completely plain and empty. 2. The same wide pill button shape and size, but in polished warm caramel wood with a fine wood grain, a thin gold rim and a chunky dark-brown lip at the bottom edge; the middle completely plain and empty. 3. A square card with softly rounded corners, warm cream paper colour, a thin gold frame and a tiny holly sprig with two red berries in the top-left corner; the middle completely plain and empty. 4. The same square card, but glowing: a bright warm-gold frame, a soft golden glow around it and a small red ribbon bow at the top centre; the middle completely plain and empty. 5. The same square card, but faded and calm: pale cream, a muted gold frame and a small round green check-mark badge in the bottom-right corner; the rest plain and empty. 6. The same square card, slightly richer and festive: a deep red frame with gold trim and a small wrapped gift with a gold ribbon peeking from the top-right corner; the middle completely plain and empty.

For the agents (English)
- Art keys `art_btn_big_green`, `art_btn_big_wood`, `art_day_tile`, `art_day_tile_today`, `art_day_tile_claimed`, `art_day_tile_big` (`tint = false`).
- Cut row (CM2-ART22, when the sheet arrives): `cut_raw.py` SOURCES entry `{"file": "icon_sheet_22.png", "cols": 3, "rows": 2, "low": 128, "high": 235, "min_part": 100, "names": [the six names in order]}`; LAYOUTS: `btn_big_green` and `btn_big_wood` `("slice", (600, 200), (100, 60, 500, 140))` (as `btn_owned`); the four `day_tile*` `("slice", (352, 352), (96, 96, 256, 256))` (corners wide enough for the holly, bow, check badge and gift). Then ART_NAMES +6 in `tools/ui/lib/Pipeline.luau`, the `requiredNames` count test +6, PC entry for the owner upload, `generate`.
- Wiring (CM2-ART22): CM2-HOTFIX1-B's kind "go" on Pick, save Start and the active tab switches to `art_btn_big_green`; the notice-dialog buttons (ReturnPanel Go "Let's go!", OpenSaves, Ok) switch to `art_btn_big_wood` (a new kind, Go leaves "go"); QuestPanel Day 1-7 labels get `UiKit.skin(label, piece)` by state (normal / today claimable / claimed / day 7 unclaimed), flat look until ready. Raw sheet stays an untracked owner file; upload is owner-only.

## Batch 23: VIP guest window (owner live 2026-12-06, base chat; task CM2-HOTFIX1-B, cut CM2-ART22)
Kurz für dich (Deutsch): den Prompt unten (vom Base-Chat festgelegt, du hast ihn schon) als einen Block schicken; das Blatt als PNG mit transparentem Hintergrund in `assets\ui\raw\` legen (der Agent benennt es in `icon_sheet_23.png` um). Prüfen: kein Text, keine Zahlen, drei Bilder nebeneinander mit Abstand; sonst "Redo only item N, keep everything else identical". Danach im Chat: "Blatt 23 liegt in assets/ui/raw". Bis dahin zeigt das VIP-Fenster einfache Symbole.

Sheet `assets/ui/raw/icon_sheet_23.png`, **3×1 row** (1536×512, three cells of 512×512), cut into 3 files, transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `vip_portrait` | wealthy gentleman shopper, top hat with holly band, red coat, gold coin | the VIP window header |
| 2 | `vip_shop` | festive shopping bag with a small fir tree and a gold star | "Let him shop · 5 Robux" button |
| 3 | `vip_send_away` | snowy wooden signpost arrow right, waving white glove | "Send away" button |

Prompt (copy as one block, verbatim):
> Next, one sheet image, 1536×512, a 3×1 row of three separate icons in exactly this order, left to right, each centred in its 512×512 cell with clear empty space between cells, same style as the earlier sheets, transparent background, no text, no letters, no numbers: 1. A friendly wealthy gentleman shopper shown from the chest up, a tall black top hat with a red holly band, a neat moustache, a warm red winter coat with a gold scarf, and a small gold coin sparkling beside him. 2. A festive paper shopping bag with rope handles, a small snowy fir tree sticking out of the top and a gold star sticker on the front. 3. A small wooden signpost with an arrow pointing to the right, a little cap of snow on top, and a waving white glove beside it, meaning goodbye.

For the agents (English)
- Art keys `art_vip_portrait`, `art_vip_shop`, `art_vip_send_away` (64×64 logical, `tint = false`).
- Wiring now (CM2-HOTFIX1-B): `UiTheme.PendingArt` maps icon names `vipportrait`, `vipshop`, `vipsendaway` to these keys, `UiTheme.IconFallback` to glyphs (as Batch 21); no ART_NAMES or manifest entry before the sheet exists.
- Cut (CM2-ART22, when the sheet arrives): SOURCES `{"file": "icon_sheet_23.png", "cols": 3, "rows": 1, "low": 128, "high": 235, "min_part": 100, "names": ["vip_portrait", "vip_shop", "vip_send_away"]}`, no LAYOUTS (plain icons); ART_NAMES +3, `requiredNames` count test +3; upload owner-only (PC entry).

## Batch 24/25: supplier tree icons (owner live 2026-12-06, base chat; task CM2-TREEICONS)
Kurz für dich (Deutsch): die zwei Prompts unten (vom Base-Chat festgelegt, wörtlich wie in PC-59) nacheinander im selben Icon-Chat je als einen Block schicken; die Blätter als PNG mit transparentem Hintergrund als `icon_sheet_24.png` und `icon_sheet_25.png` in `assets\ui\raw\` legen. Prüfen: kein Text, keine Zahlen, keine Buchstaben, je sechs Bäume in Tabellen-Reihenfolge mit Abstand; sonst "Redo only item N, keep everything else identical". Danach im Chat: "Blätter 24 und 25 liegen in assets/ui/raw". Bis die Bilder hochgeladen sind, zeigen diese 12 Baumsorten im Lieferanten das Baum-Symbol; die 5 Robux-Bäume zeigen schon ihre Produktbilder.

Sheet `assets/ui/raw/icon_sheet_24.png`, **3×2 grid** (1536×1024, six cells of 512×512), cut into 6 files, transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `tree_balsam` | a classic dense dark-green balsam fir, very symmetrical, a few small purple-brown cones near the top | Balsam Fir |
| 2 | `tree_norway` | a tall Norway spruce with gently drooping branches and long brown hanging cones | Norway Spruce |
| 3 | `tree_whitepine` | a soft fluffy white pine with long thin light-green needles in airy bunches | Eastern White Pine |
| 4 | `tree_concolor` | a full smooth fir with soft silvery blue-green needles | Concolor Fir |
| 5 | `tree_serbian` | a very slim narrow spruce, dark green with silver-white needle undersides, tips turned up | Serbian Spruce |
| 6 | `tree_nordmann` | a lush glossy deep-green Nordmann fir with wide, full, neatly layered branches | Nordmann Fir |

Prompt (copy as one block, verbatim):
> Next, one sheet image, 1536×1024, a 3×2 grid of six separate Christmas tree icons in exactly this order, row by row, left to right, each centred in its 512×512 cell with clear empty space between cells, same style as the earlier tree icons (the Douglas, Fraser, Noble and Spruce trees), transparent background, no text, no letters, no numbers: 1. A classic dense dark-green balsam fir, very symmetrical, with a few small purple-brown cones near the top. 2. A tall Norway spruce with gently drooping branches and long brown cones hanging down. 3. A soft fluffy white pine with long thin light-green needles in airy bunches. 4. A full smooth fir with soft silvery blue-green needles. 5. A very slim narrow spruce, dark green with silver-white needle undersides and branch tips turned up. 6. A lush glossy deep-green Nordmann fir with wide, full, neatly layered branches.

Sheet `assets/ui/raw/icon_sheet_25.png`, **3×2 grid** (1536×1024, six cells of 512×512), cut into 6 files, transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `tree_korean` | a compact small fir with upright violet-blue cones, silver needle undersides | Korean Fir |
| 2 | `tree_spanish` | a stiff, dense, very dark green fir with short thick needles, rugged shape | Spanish Fir |
| 3 | `tree_golden` | a spruce with bright golden-yellow needles that glow warmly | Golden Spruce |
| 4 | `tree_cypress` | a narrow upright column-shaped cypress with icy silver-blue scale-like foliage | Blue Ice Cypress |
| 5 | `tree_cedar` | a weeping cedar with blue-grey branches hanging down like a waterfall | Weeping Blue Atlas Cedar |
| 6 | `tree_giantnoble` | an extra tall, majestic noble fir with layered blue-green tiers and a small gold star on top | Giant Noble Fir |

Prompt (copy as one block, verbatim):
> Next, one sheet image, 1536×1024, a 3×2 grid of six separate Christmas tree icons in exactly this order, row by row, left to right, each centred in its 512×512 cell with clear empty space between cells, same style as the earlier tree icons, transparent background, no text, no letters, no numbers: 1. A compact small fir covered with upright violet-blue cones, needles with silver undersides. 2. A stiff, dense, very dark green fir with short thick needles and a rugged shape. 3. A spruce with bright golden-yellow needles that glow warmly. 4. A narrow upright column-shaped cypress with icy silver-blue scale-like foliage. 5. A weeping cedar with blue-grey branches hanging down like a waterfall. 6. An extra tall, majestic noble fir with layered blue-green tiers and a small gold star on top.

For the agents (English)
- Art keys `art_tree_balsam`, `art_tree_norway`, `art_tree_whitepine`, `art_tree_concolor`, `art_tree_serbian`, `art_tree_nordmann`, `art_tree_korean`, `art_tree_spanish`, `art_tree_golden`, `art_tree_cypress`, `art_tree_cedar`, `art_tree_giantnoble` (64×64 logical, `tint = false`).
- Wiring now (CM2-TREEICONS): `UiTheme.SpeciesIcons` gives each species its own icon name; `UiTheme.PendingArt` maps `treebalsam` … `treegiantnoble` to these keys and the 5 Robux trees to their uploaded `art_product_*` pictures, `UiTheme.IconFallback` to the `tree` glyph; no ART_NAMES or manifest entry before the sheets exist.
- Cut rows ready (CM2-TREEICONS): `cut_raw.py` SOURCES `{"file": "icon_sheet_24.png", "cols": 3, "rows": 2, "low": 128, "high": 235, "min_part": 100, "optional": True, "names": [the six names in order]}` and the same for `icon_sheet_25.png`, no LAYOUTS (plain icons); skipped while the raw files are missing.
- At the cut: ART_NAMES +12 in `tools/ui/lib/Pipeline.luau` (`-- CM2-TREEICONS Batches 24 and 25`), `requiredNames` count test 167 → 179. Raw sheets stay untracked owner files; upload is owner-only (PC-59 phase B).
