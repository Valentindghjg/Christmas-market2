# Advent-Belohnung und Deko-Bilder: Prompts für ChatGPT (Owner, 2026-12-03)

Planner 2026-12-03 (DECISION_LOG "2026-12-03 — owner: Advent reveal, Limited decor on Advent Sundays, missed doors lapse"); PC-35 in `docs/CLAUDE_BACKLOG.md`; Tasks CM2-ADVREVEAL (Pop-up) und CM2-DECOPICS (Deko-Bilder).

## Kurz für dich (Deutsch)
1. **Ein** ChatGPT-Chat für alles. Wenn du den alten Icon-Chat (Batch 1-7) noch hast, nimm den: dann passt der Stil von selbst. Sonst zuerst den **Stil-Prompt** unten schicken und auf "ready" warten.
2. Danach die vier Blätter nacheinander schicken: **Batch 8** (Symbole für das Pop-up), **Batch 9** (6 Advent-Deko), **Batch 10** (10 Kerzenlicht- und Frost-Deko), **Batch 11** (9 Markt-Deko). Jeder Prompt ist ein Block zum Kopieren.
3. Jedes Blatt als **PNG mit transparentem Hintergrund** herunterladen, genau so benennen wie angegeben (z. B. `icon_sheet_9.png`) und in `C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market\assets\ui\raw\` legen.
4. Prüfen, bevor du speicherst: **kein Text, keine Zahlen, keine Buchstaben** im Bild; die Bilder stehen **in der Reihenfolge der Tabelle** (Zeile für Zeile, links nach rechts); jedes Motiv hat etwas Abstand zum Nachbarn (sonst kann der Agent nicht sauber schneiden). Wenn ein Motiv nicht passt: "Redo only item N, keep everything else identical" schicken.
5. Im Chat schreiben: "PC-35: Blätter 8-11 liegen in assets/ui/raw" (auch einzeln möglich, z. B. nur Batch 9). Die Agenten schneiden; das Hochladen machst du danach mit einem Befehl, den dir der Chat schickt (wie bei PC-33).
- Das Pop-up (CM2-ADVREVEAL) wartet **nicht** auf die Bilder: es nutzt bis dahin die vorhandenen Bilder (Münze, Stern, Sanduhr). Die Deko zeigt bis dahin die 3D-Ansicht.
- Was nicht vom Bild kommt: das Wort "LIMITED" und alle Zahlen schreibt das Spiel selbst darüber (Übersetzung, Zähler).
- Abgabe für das Release am So 2026-12-06: Blätter bis **Sa 2026-12-05 12:00** (Schneiden, dein Upload, Einbau, Studio-Test). Später ist auch gut: dann kommt es mit dem ersten Update nach der Werbung.

## Style prompt (send first, only in a new chat)
> I need a set of game UI icons for my own cozy Christmas tree-selling game on Roblox. Style for every icon: glossy, chunky 3D cartoon illustration, soft studio lighting, warm Christmas colours (deep green, cranberry red, gold, cream, warm wood), a little snow where it fits, 3/4 front view, centred with a small margin, no text, no letters, no numbers, no background (transparent PNG), 1024×1024. Keep exactly this style for all following icons. Reply "ready".

## (a) Symbols you should make: Batch 8, the Advent reward pop-up
Sheet `icon_sheet_8.png`, **3×2 grid**, cut into 6 files of 1024×1024 each (shown in the game at about 80-190 px), transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `reveal_cash.png` | a big shiny gold coin tilted towards the viewer with a few smaller coins and sparkles | the big symbol when a door gives cash (the number counts up under it) |
| 2 | `reveal_reputation.png` | a big glossy gold star with a soft glow and a holly sprig | the symbol when a door gives reputation |
| 3 | `reveal_boost.png` | a golden hourglass with gold coins as sand and a small lightning spark | the symbol for Cash Rush minutes |
| 4 | `reveal_shine.png` | a soft round burst of warm golden light rays, nothing else, fading to transparent at the edge | the slowly turning shine behind the symbol |
| 5 | `badge_limited.png` | an empty wide cranberry-red ribbon banner with gold edges and folded ends, room in the middle for a word (left empty) | the "LIMITED" tag on Advent decor (the game writes the word) |
| 6 | `advent_door_missed.png` | the green Advent calendar door from Batch 5, straight front view, closed, frosted over with ice and small icicles, colours faded grey-blue | a door that was not opened on its day (missed, gone) |

Prompt (copy as one block):
> Next, one sheet image, 1536×1024, a 3×2 grid of six separate icons in exactly this order, row by row, left to right, each centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. A big shiny gold coin tilted towards the viewer, a few smaller gold coins and sparkles around it.
> 2. A big glossy gold star with a soft warm glow and a small holly sprig at its lower corner.
> 3. A golden hourglass filled with tiny gold coins instead of sand, a small bright lightning spark beside it.
> 4. A soft round burst of warm golden light rays radiating from the centre, nothing else, fading to fully transparent at the edges.
> 5. An empty wide cranberry-red ribbon banner with thin gold edges and folded ribbon ends, the middle left completely plain and empty.
> 6. A square wooden Advent calendar door seen straight from the front, closed, deep green with a thin gold frame and a gold star knob, now frosted over with ice, small icicles on the top edge, colours faded to cold grey-blue.

## (b) Decor pictures: Batches 9-11 (replace the 3D renders in the crate and the decor shop)
Rules for all three sheets: every picture shows **the same object as our 3D model** (description below), alone, 3/4 front view, standing on a small patch of snow, nothing else; same style as the icons; transparent background; no text. File names after cutting: `decor_<Id>.png` (1024×1024). Order = table order, row by row.

### Batch 9: Advent calendar decor (the 6 Limited items), sheet `icon_sheet_9.png`, 3×2
| # | Id (file `decor_<Id>.png`) | Name in game |
|---|---|---|
| 1 | AdventWreath | Door Wreath |
| 2 | AdventStarLantern | Star Lantern |
| 3 | AdventCandyLamp | Candy Cane Lamp |
| 4 | AdventSnowman | Little Snowman |
| 5 | AdventGingerbreadHut | Gingerbread Hut |
| 6 | AdventReindeerSleigh | Reindeer Sleigh |
> Next, one sheet image, 1536×1024, a 3×2 grid of six separate Christmas decoration objects in exactly this order, row by row, left to right, each alone on a small patch of snow, centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. A small free-standing deep-green wooden door in a warm wooden frame on a grey stone step, a round fir wreath with red berries, small warm lights and a red bow hanging on the door, snow on the lintel.
> 2. A tall dark wooden lamp post on a round stone base with a wooden arm, a glowing golden star lantern hanging from the arm on a short chain, snow on the base.
> 3. A tall lamp post shaped like a red-and-cream striped candy cane, curling at the top, a warm glowing lantern hanging from the curl, a stone base with snow.
> 4. A cheerful little snowman of two snowballs, a green knitted cap with a cream band and pom-pom, a striped scarf, coal eyes and buttons, a carrot nose.
> 5. A small gingerbread house with warm brown walls, a dark gingerbread roof with thick white icing like snow, candy trim on the ridge, a little chimney and a glowing window.
> 6. A red wooden sleigh with gold runners and a green seat, pulled by a small brown reindeer with antlers and a red harness, snow on the sleigh's backrest.

### Batch 10: Candlelight and Frost event decor (10 items), sheet `icon_sheet_10.png`, 5×2
| # | Id | Name in game |
|---|---|---|
| 1 | CandleArch | Candle Arch |
| 2 | CandleLanternPost | Lantern Post |
| 3 | CandleWreathStand | Advent Wreath Stand |
| 4 | CandleMiniFir | Little Candlelight Fir |
| 5 | CandleStarSled | Star Sled |
| 6 | FrostSnowflakeArch | Snowflake Arch |
| 7 | FrostIceLantern | Ice Lantern |
| 8 | FrostIgloo | Little Igloo |
| 9 | FrostPolarBear | Polar Bear |
| 10 | FrostCrystalFir | Frosted Fir |
> Next, one sheet image, 1536×1024, a 5×2 grid of ten separate Christmas decoration objects in exactly this order, row by row, left to right, each alone on a small patch of snow, centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. A wooden candle arch (a semicircular carved wooden arch on a wooden base) with small white candles with warm flames standing along the arch.
> 2. A slim dark iron lamp post with gold rings on a square stone base, a glowing lantern on top, a small lantern standing at its foot.
> 3. A small round wooden table with four legs, a fir Advent wreath with red berries lying on it, four candles on the wreath, only one candle lit.
> 4. A small fir tree in a wooden tub with dark metal bands, small clip-on candles with warm flames on its branches.
> 5. A wooden hand sled with curled runners and a rope at the front, a glowing golden star on a short mast at the back.
> 6. An arch made of clear light-blue ice blocks on a grey stone base, a big ice snowflake on top.
> 7. A lantern made of clear light-blue ice slabs and pillars with a small pointed ice roof and icicles, a warm light inside, on a snowy stone plinth.
> 8. A small round igloo of white snow blocks with an entrance tunnel, a small window and a tiny fir beside it.
> 9. A friendly cream-white polar bear standing on a light-blue ice floe, a small lantern at its feet.
> 10. A silver-frosted fir tree in a grey stone pot, pale-blue ice baubles on its branches and an ice snowflake on top.

### Batch 11: Market decor (the 9 items of the decor shop), sheet `icon_sheet_11.png`, 3×3
| # | Id | Name in game |
|---|---|---|
| 1 | MarketGiftPile | Gift Pile |
| 2 | MarketSnowyBench | Snowy Bench |
| 3 | MarketFirewoodStack | Firewood Stack |
| 4 | MarketSkateSign | Ice-Skate Sign |
| 5 | MarketSantaMailbox | Santa Mailbox |
| 6 | MarketLanternRow | Lantern Row |
| 7 | MarketLightArch | String-Light Arch |
| 8 | MarketCarouselHorse | Carousel Horse |
| 9 | MarketChristmasPyramid | Christmas Pyramid |
> Next, one sheet image, 1536×1536 (or 1024×1024 if that size is not possible), a 3×3 grid of nine separate Christmas market decoration objects in exactly this order, row by row, left to right, each alone on a small patch of snow, centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. A pile of five wrapped gift boxes of different sizes in red, green and cream with gold and red ribbons and bows.
> 2. A rustic bench of three wooden planks resting on two tree stumps, a thick layer of snow on the seat.
> 3. A covered firewood store: split logs stacked under a small slanted red roof on wooden posts, snow on the roof.
> 4. A tall wooden post with a hanging wooden picture board showing a pair of white ice skates (a picture, no words), a small round ice patch in front.
> 5. A red round-topped mailbox for letters to Santa on a dark metal post with a gold collar, a stone base with snow.
> 6. A short row of four slim iron lamp posts with glowing lanterns, joined by a fir garland with red bows and small warm lights, three tiny fir trees in front.
> 7. A big wooden arch gate on two pillars with red bands, a fir garland and warm string lights along the arch, snow on top.
> 8. A white carousel horse with a gold mane and a red saddle on a gold pole, on a round wooden platform under a small round red-and-cream canopy.
> 9. A three-tier wooden Christmas pyramid in the German Erzgebirge style, small carved figures on the tiers, candles at the corners, a wooden propeller rotor on top.

## For the agents (English)
- Cutting: `tools/ui` pipeline like CM2-SHOPART6 (`cut_raw.py`, ART_NAMES), names `reveal_cash`, `reveal_reputation`, `reveal_boost`, `reveal_shine`, `badge_limited`, `advent_door_missed`, `decor_<Id>` (25 ids, all in `GameConfig.Advent.DecorItems`, `EventConfig` packs and `GameConfig.DecorShop.Items`); art keys `art_<file name>`. Upload is owner-only (DECISION_LOG "art uploads run by the owner in batches").
- The Cocoa Machine is not decor (placement item) and keeps `art_icon_cocoa`; no picture here.
